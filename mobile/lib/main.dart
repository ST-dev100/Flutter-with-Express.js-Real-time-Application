import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp( 
      debugShowCheckedModeBanner: false,
      title: 'Real-time Demo',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const RealTimeDemoScreen(),
    );
  }
}

class RealTimeDemoScreen extends StatefulWidget {
  const RealTimeDemoScreen({super.key});

  @override
  State<RealTimeDemoScreen> createState() => _RealTimeDemoScreenState();
}

class _RealTimeDemoScreenState extends State<RealTimeDemoScreen> {
  // Socket instance
  IO.Socket? socket;
  
  // List to store received messages
  List<String> messages = [];
  
  // Text controller for sending messages
  final TextEditingController _messageController = TextEditingController();
  
  // Connection status
  bool isConnected = false;
  String connectionStatus = 'Disconnected';
  int userCount = 0;
  
  @override
  void initState() {
    super.initState();
    _connectToServer();
  }
  
  void _connectToServer() {
    try {
      // Connect to the server
      socket = IO.io(
        'http://10.0.2.2:3000', // Use 'http://localhost:3000' for iOS
        IO.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .enableAutoConnect()
          .build(),
      );
      
      // Connection events
      socket!.onConnect((_) {
        setState(() {
          isConnected = true;
          connectionStatus = 'Connected';
        });
        _addMessage('✅ Connected to server');
      });
      
      socket!.onDisconnect((_) {
        setState(() {
          isConnected = false;
          connectionStatus = 'Disconnected';
        });
        _addMessage('❌ Disconnected from server');
      });
      
      socket!.onError((error) {
        _addMessage('❌ Error: $error');
      });
      
      // Listen for user count updates
      socket!.on('user_count_update', (data) {
        setState(() {
          userCount = data;
        });
      });
      
      // Listen for events from server
      socket!.on('welcome', (data) {
        _addMessage('👋 Welcome: ${data['message']} (${data['time']})');
      });
      
      socket!.on('update', (data) {
        _addMessage('🔄 Update: ${data['message']} Count: ${data['count']}');
      });
      
      socket!.on('notification', (data) {
        _addMessage('🔔 Notification: ${data['message']}');
      });
      
      socket!.on('user_joined', (data) {
        _addMessage('👤 User joined');
      });
      
      socket!.on('user_left', (data) {
        _addMessage('👋 User left');
      });
      
      // Listen for chat messages from web or other Flutter clients
      socket!.on('chat_message', (data) {
        // Show who sent the message and what they said
        String sender = data['from'].toString().substring(0, 8);
        _addMessage('💬 ${sender}...: ${data['message']} (${data['time']})');
      });
      
      // Connect
      socket!.connect();
      
    } catch (e) {
      _addMessage('❌ Failed to connect: $e');
    }
  }
  
  void _addMessage(String message) {
    setState(() {
      messages.insert(0, message); // Add to beginning for newest first
      if (messages.length > 50) {
        messages.removeLast(); // Keep only last 50 messages
      }
    });
  }
  
  void _sendMessage() {
    if (_messageController.text.isNotEmpty && socket != null && isConnected) {
      socket!.emit('client_message', {
        'message': _messageController.text,
        'time': DateTime.now().toLocal().toString(),
      });
      _addMessage('📤 You: ${_messageController.text}');
      _messageController.clear();
    }
  }

  void _disconnect() {
    socket?.disconnect();
    setState(() {
      isConnected = false;
      connectionStatus = 'Disconnected';
    });
    _addMessage('🔌 Manually disconnected');
  }
  
  void _reconnect() {
    _disconnect();
    Future.delayed(Duration(milliseconds: 500), () {
      _connectToServer();
    });
  }
  
  @override
  void dispose() {
    socket?.disconnect();
    socket?.destroy();
    _messageController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Real-time Chat'),
        backgroundColor: isConnected ? Colors.green : Colors.red,
        actions: [
          Chip(
            label: Text('$userCount online'),
            backgroundColor: Colors.white,
          ),
          IconButton(
            icon: Icon(isConnected ? Icons.wifi : Icons.wifi_off),
            onPressed: _reconnect,
          ),
        ],
      ),
      body: Column(
        children: [
          // Status bar
          Container(
            padding: const EdgeInsets.all(12),
            color: isConnected ? Colors.green.shade50 : Colors.red.shade50,
            child: Row(
              children: [
                Icon(
                  isConnected ? Icons.check_circle : Icons.error,
                  color: isConnected ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 10),
                Text(
                  'Status: $connectionStatus',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isConnected ? Colors.green : Colors.red,
                  ),
                ),
                const Spacer(),
                Text(
                  'Messages: ${messages.length}',
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
          
          // Controls
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                // Message input
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        decoration: const InputDecoration(
                          hintText: 'Type a message and press Enter...',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: _sendMessage,
                      child: const Text('Send'),
                    ),
                  ],
                ),
                
                const SizedBox(height: 10),
                
                // Control buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      onPressed: isConnected ? _disconnect : _reconnect,
                      icon: Icon(isConnected ? Icons.close : Icons.refresh),
                      label: Text(isConnected ? 'Disconnect' : 'Connect'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isConnected ? Colors.red : Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          const Divider(height: 1),
          
          // Messages list
          Expanded(
            child: messages.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.message, size: 60, color: Colors.grey),
                        SizedBox(height: 10),
                        Text(
                          'No messages yet',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                        SizedBox(height: 5),
                        Text(
                          'Send a message to start chatting!',
                          style: TextStyle(color: Colors.grey),
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Messages from web page will appear here',
                          style: TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    reverse: true, // Show newest at bottom
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];
                      return Container(
                        margin: const EdgeInsets.symmetric(
                          vertical: 4,
                          horizontal: 8,
                        ),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _getMessageColor(message),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              _getMessageIcon(message),
                              size: 16,
                              color: _getIconColor(message),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                message,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (messages.isNotEmpty) {
            setState(() {
              messages.clear();
            });
          }
        },
        tooltip: 'Clear Messages',
        child: const Icon(Icons.clear_all),
      ),
    );
  }
  
  Color _getMessageColor(String message) {
    if (message.contains('✅') || message.contains('👋')) {
      return Colors.green.shade50;
    } else if (message.contains('❌') || message.contains('🔌')) {
      return Colors.red.shade50;
    } else if (message.contains('🔔') || message.contains('⏰')) {
      return Colors.orange.shade50;
    } else if (message.contains('💬')) {
      return message.contains('You:') ? Colors.green.shade50 : Colors.blue.shade50;
    } else if (message.contains('🔄')) {
      return Colors.purple.shade50;
    } else if (message.contains('📤')) {
      return Colors.teal.shade50;
    } else if (message.contains('👤')) {
      return Colors.indigo.shade50;
    }
    return Colors.grey.shade50;
  }
  
  IconData _getMessageIcon(String message) {
    if (message.contains('✅')) return Icons.check;
    if (message.contains('❌')) return Icons.error;
    if (message.contains('👋')) return Icons.waving_hand;
    if (message.contains('🔔')) return Icons.notifications;
    if (message.contains('⏰')) return Icons.access_time;
    if (message.contains('💬')) return message.contains('You:') ? Icons.send : Icons.chat;
    if (message.contains('🔄')) return Icons.update;
    if (message.contains('👤')) return Icons.person_add;
    if (message.contains('📤')) return Icons.send;
    return Icons.info;
  }
  
  Color _getIconColor(String message) {
    if (message.contains('✅')) return Colors.green;
    if (message.contains('❌')) return Colors.red;
    if (message.contains('👋')) return Colors.blue;
    if (message.contains('🔔')) return Colors.orange;
    if (message.contains('⏰')) return Colors.orange;
    if (message.contains('💬')) return message.contains('You:') ? Colors.green : Colors.blue;
    if (message.contains('🔄')) return Colors.purple;
    if (message.contains('👤')) return Colors.indigo;
    if (message.contains('📤')) return Colors.teal;
    return Colors.grey;
  }
}