import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class ResumeService {
  // Replace this with your actual FastAPI server URL (e.g., http://10.0.2.2:8000 for Android Emulator)
  final String baseUrl = "http://127.0.0.1:8000"; 

  /// Existing method for local file upload
  Future<Map<String, dynamic>?> processCv(File file) async {
    var request = http.MultipartRequest('POST', Uri.parse('$baseUrl/process-cv'));
    request.files.add(await http.MultipartFile.fromPath('file', file.path));
    
    var streamedResponse = await request.send();
    var response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return null;
  }

  /// NEW METHOD: Sends the Firebase Storage URL to FastAPI
  Future<Map<String, dynamic>?> processCvViaUrl(String url) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/process-cv-url'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"url": url}), // This matches your Python 'data.get("url")'
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print("Server Error: ${response.statusCode}");
        return null;
      }
    } catch (e) {
      print("Connection Error: $e");
      return null;
    }
  }
}