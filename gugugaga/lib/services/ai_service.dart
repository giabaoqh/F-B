import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/product.dart';
import '../models/combo.dart';
import '../constants.dart';

class AIService {
  // Gọi Gemini qua backend (/api/ai/chat): key nằm ở server, không nhúng trong app.
  String get _url => '${AppConstants.baseUrl}/ai/chat';

  Future<AIResponse> sendMessage(
      String userMessage, List<Product> products, List<Combo> combos, {Product? currentProduct}) async {

    final productList = products
        .map((p) => '- [${p.id}] ${p.name} - ${p.price}đ. ${p.desc ?? ""}')
        .join('\n');

    final comboList = combos
        .map((c) => '- [${c.id}] ${c.name} - ${c.price}đ. ${c.desc ?? ""}')
        .join('\n');

    String productContext = '';
    if (currentProduct != null) {
      productContext = '\nSản phẩm người dùng đang xem và muốn trao đổi cụ thể:\n- [${currentProduct.id}] ${currentProduct.name} - ${currentProduct.price}đ. Mô tả: ${currentProduct.desc ?? ""}\nHãy trả lời trực tiếp các câu hỏi liên quan đến sản phẩm này một cách nhiệt tình và đầy đủ nhất.\n';
    }

    final prompt = """
Bạn là Trợ lý AI hỗ trợ bán hàng của GuGuGaGa.
$productContext
MENU cửa hàng:
$productList

$comboList

User: "$userMessage"
Nhiệm vụ: Trả lời câu hỏi của người dùng và gợi ý món ăn phù hợp nhất.

Trả về JSON đúng cấu trúc:
{
  "text": "nội dung phản hồi (có định dạng markdown nếu cần)",
  "suggestedItems": [
    {"type": "product|combo", "id": "ID_MÓN"}
  ]
}
""";

    final response = await http
        .post(
          Uri.parse(_url),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({"prompt": prompt}),
        )
        .timeout(const Duration(seconds: 60));

    if (response.statusCode != 200) {
      if (response.statusCode == 429 || response.body.contains('Quota exceeded')) {
        return AIResponse(
          text: "Hiện tại hệ thống AI đang quá tải, bạn vui lòng đợi khoảng 30 giây rồi thử lại nhé!",
        );
      }
      try {
        final errJson = json.decode(response.body);
        final msg = errJson is Map
            ? (errJson['message'] ?? errJson['error']?['message'])?.toString()
            : null;
        if (response.statusCode == 503) {
          return AIResponse(
            text: "Trợ lý AI tạm thời đang bận. Bạn thử gửi lại sau vài giây nhé!",
          );
        }
        if (msg != null && msg.isNotEmpty) {
          return AIResponse(text: msg);
        }
      } catch (_) {}
      return AIResponse(
        text: "Không thể kết nối trợ lý AI (mã ${response.statusCode}). Vui lòng thử lại sau.",
      );
    }

    final data = json.decode(response.body);
    final rawText = data["candidates"]?[0]?["content"]?["parts"]?[0]?["text"];
    final text = rawText is String ? rawText : null;

    if (text == null || text.trim().isEmpty) {
      return AIResponse(text: "Trợ lý AI chưa có phản hồi phù hợp. Bạn thử hỏi lại nhé!");
    }

    // Try parsing JSON content
    final match = RegExp(r'\{[\s\S]*\}').firstMatch(text);

    if (match != null) {
      try {
        final jsonMap = jsonDecode(match.group(0)!);
        if (jsonMap is Map<String, dynamic>) {
          final parsedText = jsonMap["text"];
          final parsedItems = (jsonMap["suggestedItems"] as List?)
              ?.whereType<Map>()
              .map((e) => SuggestedItem.fromJson(Map<String, dynamic>.from(e)))
              .where((item) => item.id.isNotEmpty && item.type.isNotEmpty)
              .toList();
          if (parsedText is String && parsedText.trim().isNotEmpty) {
            return AIResponse(
              text: parsedText,
              suggestedItems: parsedItems,
            );
          }
        }
      } catch (_) {}
    }

    return AIResponse(text: text);
  }
}

class AIResponse {
  final String text;
  final List<SuggestedItem>? suggestedItems;
  AIResponse({required this.text, this.suggestedItems});
}

class SuggestedItem {
  final String type;
  final String id;

  SuggestedItem({required this.type, required this.id});

  factory SuggestedItem.fromJson(Map<String, dynamic> json) => SuggestedItem(
        type: json["type"]?.toString() ?? "",
        id: json["id"]?.toString() ?? "",
      );
}
