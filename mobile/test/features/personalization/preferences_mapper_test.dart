import 'package:aswani/features/personalization/data/mappers/preferences_mapper.dart';
import 'package:aswani/features/personalization/domain/entities/preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('child and accessibility filters round trip', () {
    const prefs = Preferences(
      purpose: Purpose.studying,
      companions: Companions.kids,
      needs: {Need.wheelchair},
    );
    final dto = prefs.toDto();
    expect(dto.toJson()['companions'], 'kids');
    expect(dto.toJson()['needs'], ['wheelchair']);
    expect(dto.toEntity().needs, {Need.wheelchair});
    expect(dto.toEntity().companions, Companions.kids);
  });

  test('maps answers to the snake_case API body', () {
    const prefs = Preferences(
      persona: Persona.visitor,
      stayLength: StayLength.fewDays,
      interests: {Interest.traditionalFood, Interest.nubian},
      needs: {Need.localRecommendations},
      languageCode: 'ar',
    );

    final json = prefs.toDto().toJson();

    expect(json['persona'], 'visitor');
    expect(json['purpose'], isNull);
    expect(json['stay_length'], 'few_days');
    expect(json['interests'], containsAll(['traditional_food', 'nubian']));
    expect(json['needs'], ['local_recommendations']);
    expect(json['language'], 'ar');
  });
}
