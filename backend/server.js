require("dotenv").config()
const express = require("express")
const cors = require("cors")
const http = require("http")
const socketIo = require("socket.io")

const app = express()
const server = http.createServer(app)
const io = socketIo(server, {
  cors: {
    origin: "*",
    methods: ["GET", "POST"],
  },
})

const PORT = process.env.PORT || 3000

// Middleware
app.use(cors())
app.use(express.json())

// Serve a simple HTML page for testing
app.get("/", (req, res) => {
  res.send(`
        <!DOCTYPE html>
        <html>
        <head>
            <title>Real-time Demo - Backend</title>
            <style>
                body {
                    font-family: Arial, sans-serif;
                    padding: 20px;
                    max-width: 800px;
                    margin: 0 auto;
                }
                .event {
                    background: #f0f0f0;
                    padding: 10px;
                    margin: 10px 0;
                    border-radius: 5px;
                }
                .chat-message {
                    background: #e3f2fd;
                    padding: 10px;
                    margin: 10px 0;
                    border-radius: 5px;
                    border-left: 4px solid #2196f3;
                }
                .my-message {
                    background: #e8f5e9;
                    border-left: 4px solid #4caf50;
                }
                .chat-input {
                    margin-top: 20px;
                    display: flex;
                    gap: 10px;
                }
                .chat-input input {
                    flex: 1;
                    padding: 10px;
                    border: 1px solid #ddd;
                    border-radius: 4px;
                }
                .chat-input button {
                    padding: 10px 20px;
                    background: #2196f3;
                    color: white;
                    border: none;
                    border-radius: 4px;
                    cursor: pointer;
                }
                .chat-input button:hover {
                    background: #1976d2;
                }
                .section {
                    margin: 30px 0;
                    padding: 20px;
                    background: #f9f9f9;
                    border-radius: 8px;
                }
                .controls {
                    display: flex;
                    gap: 10px;
                    margin-bottom: 20px;
                    flex-wrap: wrap;
                }
                .controls button {
                    padding: 10px 20px;
                    background: #4caf50;
                    color: white;
                    border: none;
                    border-radius: 4px;
                    cursor: pointer;
                }
                .controls button:hover {
                    background: #388e3c;
                }
                .controls button:nth-child(2) {
                    background: #ff9800;
                }
                .controls button:nth-child(2):hover {
                    background: #f57c00;
                }
                .controls button:nth-child(3) {
                    background: #f44336;
                }
                .controls button:nth-child(3):hover {
                    background: #d32f2f;
                }
            </style>
        </head>
        <body>
            <h1>Real-time Demo Backend/የእውነተኛ ጊዜ ማሳያ</h1>
            <p>Server is running on port ${PORT}</p>
            <p>Connected users: <span id="userCount">0</span></p>
        
            
            <div class="section">
                <h2>Chat Area</h2>
                <p>Send messages to all connected clients:</p>
                <div class="chat-input">
                    <input type="text" id="chatInput" placeholder="Type your message here..." onkeypress="handleKeyPress(event)">
                    <button onclick="sendChatMessage()">Send Message</button>
                </div>
            </div>
            
            <div class="section">
                <h2>Received Events & Messages</h2>
                <div id="events"></div>
            </div>
            
            <script src="/socket.io/socket.io.js"></script>
            <script>
                const socket = io();
                const eventsDiv = document.getElementById('events');
                const chatInput = document.getElementById('chatInput');
                const userCountSpan = document.getElementById('userCount');
                let userCount = 0;
                
                // Update user count
                socket.on('user_count_update', (count) => {
                    userCount = count;
                    userCountSpan.textContent = count;
                });
                
                // Listen for events from server
                socket.on('welcome', (data) => {
                    addEvent('👋 Welcome - ' + data.message + ' (Time: ' + data.time + ')', 'event');
                });
                
                socket.on('update', (data) => {
                    addEvent('🔄 Update - ' + data.message + ' (Count: ' + data.count + ')', 'event');
                });
                
                socket.on('notification', (data) => {
                    addEvent('🔔 Notification - ' + data.message, 'event');
                });
                
                socket.on('server_time', (data) => {
                    addEvent('⏰ Server Time - ' + data.time, 'event');
                });
                
                socket.on('user_joined', (data) => {
                    addEvent('👤 User ' + data.userId + ' joined the chat', 'event');
                });
                
                socket.on('user_left', (data) => {
                    addEvent('👋 User ' + data.userId + ' left the chat', 'event');
                });
                
                // Listen for chat messages from Flutter or other web clients
                socket.on('chat_message', (data) => {
                    // Check if message is from this client or others
                    const isMyMessage = data.from === socket.id;
                    const sender = isMyMessage ? 'You' : 'User ' + data.from.substring(0, 8) + '...';
                    addMessage(sender + ': ' + data.message + ' (' + data.time + ')', isMyMessage);
                });
                
                // Function to send events from server
                function sendEvent(type) {
                    fetch('/api/send-event', {
                        method: 'POST',
                        headers: {'Content-Type': 'application/json'},
                        body: JSON.stringify({ type: type })
                    });
                }
                
                // Function to send chat messages
                function sendChatMessage() {
                    const message = chatInput.value.trim();
                    if (message) {
                        // Send message to server
                        socket.emit('client_message', {
                            message: message,
                            time: new Date().toLocaleTimeString()
                        });
                        
                        // Clear input
                        chatInput.value = '';
                        
                        // Show message immediately in our own chat
                        addMessage('You: ' + message + ' (' + new Date().toLocaleTimeString() + ')', true);
                    }
                }
                
                // Handle Enter key press
                function handleKeyPress(event) {
                    if (event.key === 'Enter') {
                        sendChatMessage();
                    }
                }
                
                function addEvent(message, type) {
                    const div = document.createElement('div');
                    div.className = 'event';
                    div.textContent = message;
                    eventsDiv.prepend(div);
                }
                
                function addMessage(message, isMyMessage) {
                    const div = document.createElement('div');
                    div.className = isMyMessage ? 'chat-message my-message' : 'chat-message';
                    div.textContent = message;
                    eventsDiv.prepend(div);
                }
                
                // Connect to server
                socket.on('connect', () => {
                    addEvent('✅ Connected to server with ID: ' + socket.id, 'event');
                    socket.emit('get_user_count');
                });
                
                socket.on('disconnect', () => {
                    addEvent('❌ Disconnected from server', 'event');
                });
            </script>
        </body>
        </html>
    `)
})

// API endpoint to trigger events from server
app.post("/api/send-event", (req, res) => {
  const { type } = req.body

  switch (type) {
    case "welcome":
      io.emit("welcome", {
        message: "Hello from the server!",
        time: new Date().toLocaleTimeString(),
      })
      break
    case "update":
      io.emit("update", {
        message: "Data has been updated",
        count: Math.floor(Math.random() * 100) + 1,
      })
      break
    case "notification":
      io.emit("notification", {
        message: "New notification received!",
      })
      break
  }

  res.json({ success: true, event: type })
})

// Track connected users
let connectedUsers = new Set()

// Socket.IO connection handling
io.on("connection", (socket) => {
  console.log("New client connected:", socket.id)
  connectedUsers.add(socket.id)

  // Update user count for all clients
  io.emit("user_count_update", connectedUsers.size)

  // Send welcome message
  socket.emit("welcome", {
    message: "Welcome to the real-time demo!",
    time: new Date().toLocaleTimeString(),
  })

  // Broadcast that a new user joined
  socket.broadcast.emit("user_joined", {
    userId: socket.id,
    time: new Date().toLocaleTimeString(),
  })

  // Handle user count request
  socket.on("get_user_count", () => {
    socket.emit("user_count_update", connectedUsers.size)
  })

  // Handle custom events from client
  socket.on("client_message", (data) => {
    console.log("Message from client:", socket.id, data.message)

    // Broadcast to all OTHER clients (excluding sender)
    socket.broadcast.emit("chat_message", {
      from: socket.id,
      message: data.message,
      time: new Date().toLocaleTimeString(),
    })
  })

  // Handle disconnect
  socket.on("disconnect", () => {
    console.log("Client disconnected:", socket.id)
    connectedUsers.delete(socket.id)

    // Update user count
    io.emit("user_count_update", connectedUsers.size)

    // Notify other users
    socket.broadcast.emit("user_left", {
      userId: socket.id,
      time: new Date().toLocaleTimeString(),
    })
  })
})

server.listen(PORT, () => {
  console.log(`✅ Server running on port ${PORT}`)
  console.log(`🌐 WebSocket server ready for real-time updates`)
  console.log(`📱 Open browser to http://localhost:${PORT} to test`)
  console.log(`📱 Open Flutter app to see real-time updates`)
})
