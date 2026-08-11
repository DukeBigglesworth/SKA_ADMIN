from flask import Flask, request, jsonify
import time
from collections import defaultdict

app = Flask(__name__)

# Dictionary to store active users: { "Username": {"jobId": "...", "placeId": 123, "last_seen": 1600..., "rank": 1, "displayName": "..."} }
active_users = {}
TIMEOUT = 35  # Remove users if they haven't pinged in 35 seconds

# Command queue: { "jobId": [ {"target": "username", "command": "kill", "issuer": "admin", "issuerRank": 2, "timestamp": 1234}, ... ] }
command_queue = defaultdict(list)
COMMAND_TIMEOUT = 10  # Commands expire after 10 seconds

# Chat system: { "mode_identifier": [ {message dict}, ... ] }
# Modes: "global" (all SKA users), "server_{jobId}" (same server), "game_{placeId}" (same game)
chat_messages = defaultdict(list)
MAX_MESSAGES_PER_CHAT = 200
MESSAGE_TIMEOUT = 3600  # Messages expire after 1 hour

@app.route('/update', methods=['POST'])
def update_user():
    """Update user presence, location, and custom nametag data"""
    data = request.json or {}
    username = data.get("username")
    if username:
        user_info = active_users.get(username, {})
        user_info.update({
            "displayName":     data.get("displayName", username),
            "placeId":         data.get("placeId"),
            "jobId":           data.get("jobId"),
            "rank":            data.get("rank", 0),
            "last_seen":       time.time()
        })
        # Optional custom nametag styles set by user in Nametag Editor
        for field in ["tag", "tagColor", "glowColor", "outlineColor", "backgroundColor", "font"]:
            if field in data and data[field] is not None:
                user_info[field] = data[field]
        active_users[username] = user_info
    return jsonify({"status": "success"})

@app.route('/users', methods=['GET'])
def get_users():
    """Get all active users, clean up inactive ones"""
    current_time = time.time()
    # Clean up inactive users (e.g., players who left the game)
    to_delete = [u for u, d in active_users.items() if current_time - d["last_seen"] > TIMEOUT]
    for u in to_delete:
        del active_users[u]
        
    return jsonify(active_users)

@app.route('/command', methods=['POST'])
def send_command():
    """
    Receive admin command and queue it for target user
    Expected JSON: {
        "issuer": "username",
        "issuerRank": 1,  # 1=premium, 2=admin, 3=owner
        "target": "username",
        "command": "kill|kick|blind|bring|fling|freeze|unfreeze",
        "jobId": "server-job-id"
    }
    """
    data = request.json
    issuer = data.get("issuer")
    issuer_rank = data.get("issuerRank", 0)
    target = data.get("target")
    command = data.get("command")
    job_id = data.get("jobId")
    
    # Validate input
    if not all([issuer, target, command, job_id]):
        return jsonify({"status": "error", "message": "Missing required fields"}), 400
    
    # Server-side rank check (Lua also gates this, but double-check here)
    MIN_RANKS = {
        "bring":    1, "freeze": 1, "unfreeze": 1,
        "fling":    1, "blind":  1,
        "kill":     2, "respawn": 2, "crash": 2, "kick": 2,
        "givenametag": 3,
    }
    required_rank = MIN_RANKS.get(command, 1)
    if issuer_rank < required_rank:
        return jsonify({"status": "error", "message": f"Insufficient rank for command '{command}' (requires rank {required_rank})"}), 403
    
    # Check if target exists and is in the same server
    target_data = active_users.get(target)
    if not target_data:
        return jsonify({"status": "error", "message": "Target user not found or not online"}), 404
    
    if target_data.get("jobId") != job_id:
        return jsonify({"status": "error", "message": "Target is in a different server"}), 400
    
    # Validate permission hierarchy (can't target higher or equal rank unless owner)
    target_rank = target_data.get("rank", 0)
    if issuer_rank < 3 and target_rank >= issuer_rank:
        return jsonify({"status": "error", "message": "Cannot target users of equal or higher rank"}), 403
    
    # Queue the command
    command_entry = {
        "target":      target,
        "command":     command,
        "issuer":      issuer,
        "issuerRank":  issuer_rank,
        "timestamp":   time.time()
    }
    command_queue[job_id].append(command_entry)
    
    # Log format: "(username) (rank) killed/kicked/blinded/brought (username (rank))"
    rank_names = {0: "free", 1: "premium", 2: "admin", 3: "owner"}
    issuer_rank_name = rank_names.get(issuer_rank, "unknown")
    target_rank_name = rank_names.get(target_rank, "free")
    
    action_past = {
        "kill":     "killed",
        "kick":     "kicked", 
        "blind":    "blinded",
        "bring":    "brought",
        "fling":    "flung",
        "freeze":   "froze",
        "unfreeze": "unfroze",
        "respawn":  "respawned",
        "crash":    "crashed",
    }.get(command, command + "ed")
    
    log_message = f"({issuer}) ({issuer_rank_name}) {action_past} ({target}) ({target_rank_name})"
    print(f"[COMMAND] {log_message}")
    
    return jsonify({
        "status":  "success", 
        "message": f"Command queued for {target}",
        "log":     log_message
    })

@app.route('/commands/<job_id>', methods=['GET'])
def get_commands(job_id):
    """
    Get pending commands for a specific server
    Target users poll this endpoint to check if they have pending commands
    Query param: ?username=xyz
    """
    username = request.args.get('username')
    if not username:
        return jsonify({"status": "error", "message": "Username required"}), 400
    
    current_time = time.time()
    
    # Get commands for this jobId targeted at this user
    job_commands = command_queue.get(job_id, [])
    user_commands = []
    remaining_commands = []
    
    for cmd in job_commands:
        # Remove expired commands
        if current_time - cmd["timestamp"] > COMMAND_TIMEOUT:
            continue
            
        if cmd["target"] == username:
            user_commands.append(cmd)
        else:
            remaining_commands.append(cmd)
    
    # Update queue (remove expired + claimed commands)
    command_queue[job_id] = remaining_commands
    
    return jsonify({
        "status":   "success",
        "commands": user_commands
    })

@app.route('/chat/send', methods=['POST'])
def send_chat_message():
    """
    Send a chat message
    Expected JSON: {
        "username":    "roblox_username",
        "displayName": "Schwein",
        "rank":        3,
        "message":     "message text",
        "mode":        "global|game|server",
        "jobId":       "server-job-id",   # required for server mode
        "placeId":     123                # required for game mode
    }
    """
    data = request.json
    username     = data.get("username")
    display_name = data.get("displayName", data.get("username", "?"))
    rank         = data.get("rank", 0)
    message      = data.get("message", "").strip()
    mode         = data.get("mode", "global")
    job_id       = data.get("jobId")
    place_id     = data.get("placeId")
    
    if not username or not message:
        return jsonify({"status": "error", "message": "Missing username or message"}), 400

    if len(message) > 200:
        message = message[:200]
    
    # Determine chat identifier
    if mode == "global":
        chat_id = "global"
    elif mode == "server" and job_id:
        chat_id = f"server_{job_id}"
    elif mode == "game" and place_id:
        chat_id = f"game_{place_id}"
    else:
        return jsonify({"status": "error", "message": "Invalid mode or missing identifiers"}), 400
    
    # Create message entry
    message_entry = {
        "username":    username,
        "displayName": display_name,
        "rank":        rank,
        "message":     message,
        "timestamp":   time.time()
    }
    
    # Add to chat
    chat_messages[chat_id].append(message_entry)
    
    # Trim old messages
    if len(chat_messages[chat_id]) > MAX_MESSAGES_PER_CHAT:
        chat_messages[chat_id] = chat_messages[chat_id][-MAX_MESSAGES_PER_CHAT:]
    
    print(f"[CHAT] [{mode.upper()}] {display_name} ({username}): {message}")
    
    return jsonify({"status": "success", "message": "Message sent"})

@app.route('/chat/get', methods=['GET'])
def get_chat_messages():
    """
    Get chat messages (auto-polled by all clients every 3s)
    Query params: ?mode=global|game|server&jobId=xyz&placeId=123&since=timestamp
    Returns only messages newer than 'since' so clients only get new ones.
    """
    mode     = request.args.get('mode', 'global')
    job_id   = request.args.get('jobId')
    place_id = request.args.get('placeId')
    since    = float(request.args.get('since', 0))
    
    # Determine chat identifier
    if mode == "global":
        chat_id = "global"
    elif mode == "server" and job_id:
        chat_id = f"server_{job_id}"
    elif mode == "game" and place_id:
        chat_id = f"game_{place_id}"
    else:
        return jsonify({"status": "error", "message": "Invalid mode or missing identifiers"}), 400
    
    # Clean up expired messages
    current_time = time.time()
    chat_messages[chat_id] = [
        msg for msg in chat_messages.get(chat_id, [])
        if current_time - msg["timestamp"] < MESSAGE_TIMEOUT
    ]
    
    # Return only messages newer than 'since' timestamp
    messages = [
        msg for msg in chat_messages.get(chat_id, [])
        if msg["timestamp"] > since
    ]
    
    return jsonify({
        "status":   "success",
        "messages": messages,
        "count":    len(messages)
    })

if __name__ == '__main__':
    import socket
    # Get local IP so you know what to port-forward
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80))
        local_ip = s.getsockname()[0]
        s.close()
    except Exception:
        local_ip = "unknown"

    print("=" * 60)
    print("[SKA Bridge] Starting...")
    print(f"[SKA Bridge] Local IP:   http://{local_ip}:5000")
    print("[SKA Bridge] Listening:  0.0.0.0:5000 (all interfaces)")
    print()
    print("  TO LET YOUR FRIEND CONNECT:")
    print("  1. Port-forward port 5000 on your router to this PC")
    print(f"     (forward TCP 5000 → {local_ip})")
    print("  2. Find your PUBLIC IP at https://whatismyip.com")
    print("  3. In SKA_ADMIN_FINAL.lua change LocalHostURL to:")
    print('     LocalHostURL = "http://YOUR_PUBLIC_IP:5000"')
    print()
    print("  OR use ngrok for instant no-port-forward tunneling:")
    print("  1. Install ngrok: https://ngrok.com/download")
    print("  2. Run: ngrok http 5000")
    print("  3. Copy the https://xxxx.ngrok.io URL into LocalHostURL")
    print("=" * 60)
    print()
    print("[SKA Bridge] Endpoints:")
    print("  POST /update                          - Register user presence (+ displayName)")
    print("  GET  /users                           - List active SKA users")
    print("  POST /command                         - Send admin command (rank validated)")
    print("  GET  /commands/<jobId>?username=xyz   - Poll for pending commands")
    print("  POST /chat/send                       - Send chat message (global/game/server)")
    print("  GET  /chat/get                        - Fetch new chat messages (since=timestamp)")
    print()

    # 0.0.0.0 means accept from ALL network interfaces, not just localhost
    app.run(host="0.0.0.0", port=5000, debug=False)