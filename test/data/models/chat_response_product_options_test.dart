import 'package:flutter_test/flutter_test.dart';
import 'package:hisabwalla/data/models/chat_response_model.dart';
import 'package:hisabwalla/domain/entities/product_option_group.dart';

void main() {
  group('ChatResponseModel.productOptions', () {
    test('parses option groups and drops empty ones', () {
      final model = ChatResponseModel.fromJson(<String, Object?>{
        'reply': "'masmati rice' — kaunsa product?",
        'product_options': <Object?>[
          <String, Object?>{
            'item_name': 'masmati rice',
            'options': <Object?>['zeeba super basmati rice', '', 'aeroplane royal basmati'],
          },
          <String, Object?>{'item_name': 'x', 'options': <Object?>[]},
        ],
      });

      expect(model.productOptions, const <ProductOptionGroup>[
        ProductOptionGroup(
          itemName: 'masmati rice',
          options: <String>['zeeba super basmati rice', 'aeroplane royal basmati'],
        ),
      ]);
    });

    test('is empty when the backend does not send it', () {
      final model = ChatResponseModel.fromJson(<String, Object?>{'reply': 'ok'});

      expect(model.productOptions, isEmpty);
    });
  });
}
