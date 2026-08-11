# 🌐 SKA Admin Web Dashboard & 24/7 Cloud Host Guide

This project includes a complete Node.js Web App & REST API Bridge with an interactive **Glassmorphism Web Control Dashboard**.

---

## 🚀 Running Locally on your PC

1. Open Terminal/PowerShell in this folder (`SKA_ADMIN`)
2. Install dependencies:
   ```bash
   npm install
   ```
3. Start the server:
   ```bash
   npm start
   ```
4. Open **http://localhost:5000** in your browser to access the Web Control Center!
5. In `SKA_ADMIN_FINAL.lua`, set:
   ```lua
   LocalHostURL = "http://localhost:5000"
   ```

---

## ☁️ Deploying to the Cloud (No Local PC Host Needed!)

### Option A: Render.com (Recommended — 100% Free 24/7 Hosting)
1. Push this `SKA_ADMIN` folder to GitHub.
2. Go to [Render.com](https://render.com) and create a **Web Service**.
3. Select your repository. Render automatically detects Node.js and `render.yaml`.
4. Click **Deploy**. Render gives you a free 24/7 URL like:
   `https://ska-admin-bridge.onrender.com`
5. In `SKA_ADMIN_FINAL.lua`, set:
   ```lua
   LocalHostURL = "https://ska-admin-bridge.onrender.com"
   ```
   *Now your friends and other players can use SKA Admin anytime without your PC needing to run Python!*

---

### Option B: Netlify / Vercel
1. Push this folder to GitHub.
2. Connect your repository to [Netlify](https://netlify.com) or [Vercel](https://vercel.com).
3. Set build command `npm install` and directory `public`.
4. Click Deploy!

---

## 🌟 Web Dashboard Features

- 👥 **Live Online Player Tracker**: Real-time table of all active SKA users, their ranks, game IDs, and custom nametags.
- 🎯 **Web Command Center**: Execute `Kill`, `Fling`, `Bring`, `Freeze`, `Unfreeze`, `Blind`, `Respawn` directly from your browser!
- 💬 **Live Global & Game Chat**: View and send chat messages to in-game players live from your phone or PC browser.
