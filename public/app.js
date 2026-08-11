document.addEventListener('DOMContentLoaded', () => {
  const usersTableBody = document.getElementById('usersTableBody');
  const targetSelect = document.getElementById('targetSelect');
  const onlineCountText = document.getElementById('onlineCountText');
  const chatCountText = document.getElementById('chatCountText');
  const refreshUsersBtn = document.getElementById('refreshUsersBtn');
  const commandForm = document.getElementById('commandForm');
  const commandSelect = document.getElementById('commandSelect');
  const cmdLog = document.getElementById('cmdLog');
  const chatBox = document.getElementById('chatBox');
  const chatForm = document.getElementById('chatForm');
  const chatInput = document.getElementById('chatInput');
  const serverUrlCode = document.getElementById('serverUrlCode');
  const copyUrlBtn = document.getElementById('copyUrlBtn');

  let activeChatMode = 'global';
  let lastChatTimestamp = 0;
  let activeUsersCache = {};

  // Display current window URL for guide
  if (serverUrlCode) {
    serverUrlCode.textContent = window.location.origin;
  }

  if (copyUrlBtn) {
    copyUrlBtn.addEventListener('click', () => {
      navigator.clipboard.writeText(window.location.origin);
      copyUrlBtn.textContent = 'Copied!';
      setTimeout(() => copyUrlBtn.textContent = 'Copy', 2000);
    });
  }

  const RANK_BADGES = {
    0: '<span class="user-badge badge-free">Free</span>',
    1: '<span class="user-badge badge-premium">Premium</span>',
    2: '<span class="user-badge badge-admin">Admin</span>',
    3: '<span class="user-badge badge-owner">Owner</span>',
  };

  const RANK_COLORS = {
    0: '#a0a0a0',
    1: '#ebb432',
    2: '#eb3232',
    3: '#ff3264',
  };

  // 1. Fetch Users
  async function fetchUsers() {
    try {
      const res = await fetch('/users');
      if (!res.ok) return;
      const users = await res.json();
      activeUsersCache = users;

      const userEntries = Object.entries(users);
      onlineCountText.textContent = `${userEntries.length} Online Players`;

      // Update Target Select
      targetSelect.innerHTML = '<option value="">-- Choose Online Player --</option>';
      userEntries.forEach(([username, data]) => {
        const opt = document.createElement('option');
        opt.value = username;
        opt.textContent = `${data.displayName || username} (@${username}) - JobId: ${data.jobId || '?'}`;
        targetSelect.appendChild(opt);
      });

      // Update Table
      if (userEntries.length === 0) {
        usersTableBody.innerHTML = '<tr><td colspan="5" class="empty-msg">No active SKA users connected. Execute SKA_ADMIN_FINAL.lua in-game!</td></tr>';
        return;
      }

      usersTableBody.innerHTML = '';
      userEntries.forEach(([username, data]) => {
        const tr = document.createElement('tr');
        const badgeHtml = RANK_BADGES[data.rank] || RANK_BADGES[0];
        const placeId = data.placeId || 'N/A';
        const jobId = data.jobId ? (data.jobId.substring(0, 12) + '...') : 'N/A';

        tr.innerHTML = `
          <td>
            <strong>${escapeHtml(data.displayName || username)}</strong><br>
            <small style="color:var(--text-dim)">@${escapeHtml(username)}</small>
          </td>
          <td>${badgeHtml}</td>
          <td><code>${placeId}</code></td>
          <td title="${escapeHtml(data.jobId || '')}"><code>${jobId}</code></td>
          <td>
            <div class="action-btns">
              <button class="btn-act" onclick="quickCommand('${username}', 'kill', '${data.jobId}')">💀 Kill</button>
              <button class="btn-act" onclick="quickCommand('${username}', 'fling', '${data.jobId}')">🚀 Fling</button>
              <button class="btn-act" onclick="quickCommand('${username}', 'freeze', '${data.jobId}')">❄ Freeze</button>
            </div>
          </td>
        `;
        usersTableBody.appendChild(tr);
      });
    } catch (err) {
      console.error('Error fetching users:', err);
    }
  }

  // Quick Command Helper
  window.quickCommand = async (target, command, jobId) => {
    if (!target || !jobId) return alert('Missing target or jobId');
    try {
      const res = await fetch('/command', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          issuer: 'WebAdmin',
          issuerRank: 3, // Web Dashboard has Owner permissions
          target,
          command,
          jobId
        })
      });
      const result = await res.json();
      cmdLog.textContent = result.message || 'Command executed!';
      setTimeout(() => cmdLog.textContent = '', 4000);
    } catch (err) {
      alert('Error sending command');
    }
  };

  // 2. Command Form Handler
  commandForm.addEventListener('submit', async (e) => {
    e.preventDefault();
    const target = targetSelect.value;
    const command = commandSelect.value;
    if (!target) return alert('Please select a target player');

    const userData = activeUsersCache[target];
    if (!userData || !userData.jobId) return alert('Target user or JobId not found');

    await window.quickCommand(target, command, userData.jobId);
  });

  // 3. Chat Tabs & Polling
  document.querySelectorAll('.chat-tab').forEach(tab => {
    tab.addEventListener('click', () => {
      document.querySelectorAll('.chat-tab').forEach(t => t.classList.remove('active'));
      tab.classList.add('active');
      activeChatMode = tab.dataset.mode;
      lastChatTimestamp = 0;
      chatBox.innerHTML = '';
      fetchChat();
    });
  });

  async function fetchChat() {
    try {
      const params = new URLSearchParams({
        mode: activeChatMode,
        since: lastChatTimestamp
      });
      const res = await fetch(`/chat/get?${params}`);
      if (!res.ok) return;
      const data = await res.json();

      if (data.messages && data.messages.length > 0) {
        // Clear empty indicator if present
        if (chatBox.querySelector('.chat-empty')) {
          chatBox.innerHTML = '';
        }

        data.messages.forEach(msg => {
          if (msg.timestamp > lastChatTimestamp) {
            lastChatTimestamp = msg.timestamp;
          }

          const msgDiv = document.createElement('div');
          msgDiv.className = 'chat-msg';
          const color = RANK_COLORS[msg.rank] || '#a0a0a0';
          msgDiv.style.borderLeftColor = color;

          const disp = escapeHtml(msg.displayName || msg.username || 'Anon');
          const txt = escapeHtml(msg.message);

          msgDiv.innerHTML = `
            <div class="chat-msg-header" style="color:${color}">${disp} <span style="font-weight:normal;opacity:0.7">(@${escapeHtml(msg.username)})</span></div>
            <div class="chat-msg-text">${txt}</div>
          `;
          chatBox.appendChild(msgDiv);
        });

        chatBox.scrollTop = chatBox.scrollHeight;
      }
    } catch (err) {
      console.error('Error fetching chat:', err);
    }
  }

  // 4. Send Web Chat Message
  chatForm.addEventListener('submit', async (e) => {
    e.preventDefault();
    const text = chatInput.value.trim();
    if (!text) return;
    chatInput.value = '';

    try {
      await fetch('/chat/send', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          username: 'WebAdmin',
          displayName: '🌐 Web Dashboard',
          rank: 3,
          message: text,
          mode: activeChatMode
        })
      });
      fetchChat();
    } catch (err) {
      console.error('Error sending chat:', err);
    }
  });

  // Helper escape HTML
  function escapeHtml(str) {
    return String(str).replace(/[&<>"']/g, m => ({
      '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#039;'
    })[m]);
  }

  // Auto Polling
  refreshUsersBtn.addEventListener('click', fetchUsers);
  fetchUsers();
  fetchChat();
  setInterval(fetchUsers, 4000);
  setInterval(fetchChat, 3000);
});
