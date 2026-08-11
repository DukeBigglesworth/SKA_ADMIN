const express = require('express');
const cors = require('cors');
const path = require('path');

const app = express();
const PORT = process.env.PORT || 5000;

app.use(cors());
app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));

// State storage
let activeUsers = {};
let commandQueue = {}; // { jobId: [ { target, command, issuer, issuerRank, timestamp } ] }
let chatMessages = {}; // { modeId: [ { username, displayName, rank, message, timestamp } ] }

const TIMEOUT = 35; // seconds before inactive user is removed
const COMMAND_TIMEOUT = 10; // seconds before command expires
const MAX_CHAT_MESSAGES = 200;
const MESSAGE_TIMEOUT = 3600; // 1 hour

const MIN_RANKS = {
    bring: 1, freeze: 1, unfreeze: 1,
    fling: 1, blind: 1,
    kill: 2, respawn: 2, crash: 2, kick: 2,
    givenametag: 3,
};

const RANK_NAMES = { 0: "free", 1: "premium", 2: "admin", 3: "owner" };

// Clean inactive users helper
function cleanupActiveUsers() {
    const now = Date.now() / 1000;
    for (const [user, data] of Object.entries(activeUsers)) {
        if (now - data.last_seen > TIMEOUT) {
            delete activeUsers[user];
        }
    }
}

// ==========================================
// REST API ENDPOINTS (Compatible with Lua)
// ==========================================

// POST /update — Register / Ping User Presence
app.post('/update', (req, res) => {
    const data = req.body || {};
    const username = data.username;
    if (username) {
        const existing = activeUsers[username] || {};
        activeUsers[username] = {
            ...existing,
            username: username,
            displayName: data.displayName || username,
            placeId: data.placeId,
            jobId: data.jobId,
            rank: data.rank || 0,
            last_seen: Date.now() / 1000,
        };
        
        // Optional custom tag formatting
        ["tag", "tagColor", "glowColor", "outlineColor", "backgroundColor", "font"].forEach(field => {
            if (data[field] !== undefined && data[field] !== null) {
                activeUsers[username][field] = data[field];
            }
        });
    }
    res.json({ status: "success" });
});

// GET /users — List Active Users
app.get('/users', (req, res) => {
    cleanupActiveUsers();
    res.json(activeUsers);
});

// POST /command — Queue Admin Command
app.post('/command', (req, res) => {
    const { issuer, issuerRank = 0, target, command, jobId } = req.body || {};

    if (!issuer || !target || !command || !jobId) {
        return res.status(400).json({ status: "error", message: "Missing required fields" });
    }

    const reqRank = MIN_RANKS[command] || 1;
    if (issuerRank < reqRank) {
        return res.status(403).json({ status: "error", message: `Insufficient rank (requires rank ${reqRank})` });
    }

    cleanupActiveUsers();
    const targetData = activeUsers[target];
    if (!targetData) {
        return res.status(404).json({ status: "error", message: "Target user not online" });
    }

    if (targetData.jobId !== jobId) {
        return res.status(400).json({ status: "error", message: "Target is in a different server" });
    }

    if (issuerRank < 3 && (targetData.rank || 0) >= issuerRank) {
        return res.status(403).json({ status: "error", message: "Cannot target equal or higher rank" });
    }

    if (!commandQueue[jobId]) commandQueue[jobId] = [];
    commandQueue[jobId].push({
        target,
        command,
        issuer,
        issuerRank,
        timestamp: Date.now() / 1000
    });

    console.log(`[COMMAND] (${issuer}) [${RANK_NAMES[issuerRank]}] executed ${command} on (${target})`);

    res.json({
        status: "success",
        message: `Command '${command}' queued for ${target}`
    });
});

// GET /commands/:jobId — Poll Pending Commands
app.get('/commands/:jobId', (req, res) => {
    const jobId = req.params.jobId;
    const username = req.query.username;
    if (!username) {
        return res.status(400).json({ status: "error", message: "Username required" });
    }

    const now = Date.now() / 1000;
    const queued = commandQueue[jobId] || [];
    const userCmds = [];
    const remaining = [];

    for (const cmd of queued) {
        if (now - cmd.timestamp > COMMAND_TIMEOUT) continue; // expired
        if (cmd.target === username) {
            userCmds.push(cmd);
        } else {
            remaining.push(cmd);
        }
    }

    commandQueue[jobId] = remaining;

    res.json({
        status: "success",
        commands: userCmds
    });
});

// POST /chat/send — Send Chat Message
app.post('/chat/send', (req, res) => {
    const { username, displayName, rank = 0, message = "", mode = "global", jobId, placeId } = req.body || {};

    if (!username || !message.trim()) {
        return res.status(400).json({ status: "error", message: "Missing username or message" });
    }

    let chatId = "global";
    if (mode === "server" && jobId) chatId = `server_${jobId}`;
    else if (mode === "game" && placeId) chatId = `game_${placeId}`;

    if (!chatMessages[chatId]) chatMessages[chatId] = [];

    const msgEntry = {
        username,
        displayName: displayName || username,
        rank,
        message: message.trim().substring(0, 200),
        timestamp: Date.now() / 1000
    };

    chatMessages[chatId].push(msgEntry);

    if (chatMessages[chatId].length > MAX_CHAT_MESSAGES) {
        chatMessages[chatId] = chatMessages[chatId].slice(-MAX_CHAT_MESSAGES);
    }

    console.log(`[CHAT] [${mode.toUpperCase()}] ${displayName}: ${message}`);

    res.json({ status: "success", message: "Sent" });
});

// GET /chat/get — Fetch Chat Messages
app.get('/chat/get', (req, res) => {
    const mode = req.query.mode || "global";
    const jobId = req.query.jobId;
    const placeId = req.query.placeId;
    const since = parseFloat(req.query.since || 0);

    let chatId = "global";
    if (mode === "server" && jobId) chatId = `server_${jobId}`;
    else if (mode === "game" && placeId) chatId = `game_${placeId}`;

    const now = Date.now() / 1000;
    const msgs = (chatMessages[chatId] || []).filter(m => now - m.timestamp < MESSAGE_TIMEOUT);
    chatMessages[chatId] = msgs;

    const newMsgs = msgs.filter(m => m.timestamp > since);

    res.json({
        status: "success",
        messages: newMsgs,
        count: newMsgs.length
    });
});

// GET /api/stats — Web Dashboard Stats
app.get('/api/stats', (req, res) => {
    cleanupActiveUsers();
    res.json({
        onlineCount: Object.keys(activeUsers).length,
        activeUsers: activeUsers,
        chatCount: Object.values(chatMessages).reduce((acc, arr) => acc + arr.length, 0),
        uptime: process.uptime()
    });
});

app.listen(PORT, '0.0.0.0', () => {
    console.log("==================================================");
    console.log(`[SKA Web Bridge & Dashboard] Running on port ${PORT}`);
    console.log(`Web Control Dashboard: http://localhost:${PORT}`);
    console.log("==================================================");
});
