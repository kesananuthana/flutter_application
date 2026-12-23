import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:uuid/uuid.dart';

class Chatbot extends StatefulWidget {
  const Chatbot({super.key});

  @override
  State<Chatbot> createState() => _ChatbotState();
}

class _ChatbotState extends State<Chatbot> {
  bool isChatOpen = false;
  bool isLoading = false;

  final TextEditingController messageController = TextEditingController();

  final ScrollController scrollController = ScrollController();

  final List<Map<String, String>> messages = [];

  final String sessionId = const Uuid().v4();

  final String apiUrl = "http://127.0.0.1:8000/chat";

  Future<void> sendMessage() async {
    String question = messageController.text.trim();

    if (question.isEmpty || isLoading) return;

    setState(() {
      messages.add({"role": "user", "message": question});

      isLoading = true;
      messageController.clear();
    });

    scrollToBottom();

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"session_id": sessionId, "message": question}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (mounted) {
          setState(() {
            messages.add({
              "role": "bot",
              "message": data["answer"]?.toString() ?? "No response received.",
            });
          });
        }
      } else {
        throw Exception("API failed: ${response.statusCode} ${response.body}");
      }
    } catch (e) {
      debugPrint("Chatbot Error: $e");

      if (mounted) {
        setState(() {
          messages.add({
            "role": "bot",
            "message": "Something went wrong. Please try again.",
          });
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });

        scrollToBottom();
      }
    }
  }

  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      right: 20,
      bottom: 20,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (isChatOpen)
            Container(
              width: 320,
              height: 420,
              margin: const EdgeInsets.only(bottom: 15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: Colors.teal,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(16),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            "AI Assistant",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              isChatOpen = false;
                            });
                          },
                          icon: const Icon(Icons.close, color: Colors.white),
                        ),
                      ],
                    ),
                  ),

                  // Messages
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.all(10),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final item = messages[index];
                        final isUser = item["role"] == "user";

                        return Align(
                          alignment:
                              isUser
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 5),
                            padding: const EdgeInsets.all(10),
                            constraints: const BoxConstraints(maxWidth: 240),
                            decoration: BoxDecoration(
                              color:
                                  isUser ? Colors.teal : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              item["message"]!,
                              style: TextStyle(
                                color: isUser ? Colors.white : Colors.black,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Loading indicator
                  if (isLoading)
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: Row(
                        children: [
                          SizedBox(
                            height: 15,
                            width: 15,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 8),
                          Text("Typing..."),
                        ],
                      ),
                    ),

                  // Input field
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: messageController,
                            onSubmitted: (_) => sendMessage(),
                            decoration: InputDecoration(
                              hintText: "Type a message...",
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: isLoading ? null : sendMessage,
                          icon: const Icon(Icons.send, color: Colors.teal),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

          // Floating icon
          FloatingActionButton(
            backgroundColor: Colors.teal,
            onPressed: () {
              setState(() {
                isChatOpen = !isChatOpen;
              });
            },
            child: Icon(
              isChatOpen ? Icons.close : FontAwesomeIcons.message,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
