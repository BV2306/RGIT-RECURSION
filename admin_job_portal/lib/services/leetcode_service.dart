import 'dart:convert';
import 'package:http/http.dart' as http;


class LeetCodeService {
  static const String _url = "https://leetcode.com/graphql/";


  Future<Map<String, dynamic>> fetchCompleteStats(String username) async {
    final response = await http.post(
      Uri.parse(_url),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "query": """
          query getFullStats(\$username: String!) {
            userContestRanking(username: \$username) {
              rating
              globalRanking
              topPercentage
            }
            userProfileUserQuestionProgressV2(userSlug: \$username) {
              numAcceptedQuestions { count difficulty }
            }
            matchedUser(username: \$username) {
              badges {
                id
                name
                displayName
                icon
                creationDate
                medal {
                  config {
                    iconGif
                  }
                }
              }
            }
          }
        """,
        "variables": {"username": username}
      }),
    );


    if (response.statusCode == 200) {
      return jsonDecode(response.body)['data'];
    } else {
      throw Exception("Failed to fetch LeetCode data");
    }
  }
}

