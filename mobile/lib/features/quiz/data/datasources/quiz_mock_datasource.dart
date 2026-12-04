import '../../../../core/assets/app_images.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/errors/failure.dart';
import 'quiz_datasource.dart';

/// Six short quizzes about Aswan in both languages, answering like contract
/// v0.4. Facts follow common references (Britannica; UNESCO, Nubian
/// Monuments from Abu Simbel to Philae). Results last for the session.
class QuizMockDataSource implements QuizDataSource {
  QuizMockDataSource({
    this.delay = const Duration(milliseconds: 350),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Duration delay;
  final DateTime Function() _now;

  static const int xpPerAnswer = 20;

  /// quiz id -> best number of right answers.
  final Map<String, int> _best = {};
  final List<Map<String, dynamic>> _recent = [];

  Future<void> _wait() => Future<void>.delayed(delay);

  // q(id, en, ar, options as [en, ar] pairs, right index, explanation)
  static Map<String, dynamic> _q(
    String id,
    String en,
    String ar,
    List<List<String>> options,
    int right,
    String whyEn,
    String whyAr,
  ) => {
    'id': id,
    'text_en': en,
    'text_ar': ar,
    'options': [
      for (var i = 0; i < options.length; i++)
        {
          'id': '${id}_${String.fromCharCode(97 + i)}',
          'text_en': options[i][0],
          'text_ar': options[i][1],
        },
    ],
    '_right': '${id}_${String.fromCharCode(97 + right)}',
    '_why_en': whyEn,
    '_why_ar': whyAr,
  };

  static final List<Map<String, dynamic>> _quizzes = [
    {
      'id': 'nile_history',
      'title_en': 'Between the Nile & history',
      'title_ar': 'بين النيل والتاريخ',
      'subtitle_en': 'Two minutes to discover something new',
      'subtitle_ar': 'دقيقتان لتكتشف شيئًا جديدًا',
      'image': AppImages.philaeTemple,
      'minutes': 2,
      'difficulty': 'medium',
      'is_featured': true,
      'questions': [
        _q(
          'nh1',
          'What did the ancient Greeks call Aswan?',
          'ماذا أطلق الإغريق القدماء على أسوان؟',
          [
            ['Syene', 'سيين'],
            ['Memphis', 'ممفيس'],
            ['Thebes', 'طيبة'],
            ['Alexandria', 'الإسكندرية'],
          ],
          0,
          'The Greeks called the town Syene; the name SYENU comes from it.',
          'سمّى الإغريق المدينة «سيين»، ومنها جاء اسم SYENU.',
        ),
        _q(
          'nh2',
          'What did the Nilometer on Elephantine Island measure?',
          'ماذا كان يقيس مقياس النيل في جزيرة الفنتين؟',
          [
            ['The temperature', 'درجة الحرارة'],
            ["The Nile's water level", 'منسوب مياه النيل'],
            ['The time of day', 'الوقت'],
            ['The distance to Cairo', 'المسافة إلى القاهرة'],
          ],
          1,
          'Its steps showed how high the flood rose, which helped predict the '
              'harvest.',
          'كانت درجاته تُظهر ارتفاع الفيضان، فيساعد ذلك على توقّع المحصول.',
        ),
        _q(
          'nh3',
          "Elephantine's ancient name, Abu, is linked to which trade?",
          'يرتبط اسم الفنتين القديم «آبو» بأي تجارة؟',
          [
            ['Silk', 'الحرير'],
            ['Coffee', 'البن'],
            ['Ivory', 'العاج'],
            ['Tea', 'الشاي'],
          ],
          2,
          'Abu means elephant: the island was a market for ivory from the '
              'south.',
          '«آبو» تعني الفيل، فقد كانت الجزيرة سوقًا للعاج القادم من الجنوب.',
        ),
      ],
    },
    {
      'id': 'history',
      'title_en': 'History of Aswan',
      'title_ar': 'تاريخ أسوان',
      'subtitle_en': 'A city at the crossroads of stories',
      'subtitle_ar': 'مدينة عند ملتقى الحكايات',
      'image': AppImages.onboardingTemple,
      'minutes': 2,
      'difficulty': 'easy',
      'questions': [
        _q(
          'hi1',
          'Which river is Aswan on?',
          'على أي نهر تقع أسوان؟',
          [
            ['Nile', 'النيل'],
            ['Amazon', 'الأمازون'],
            ['Danube', 'الدانوب'],
            ['Seine', 'السين'],
          ],
          0,
          'Aswan lies on the Nile in southern Egypt.',
          'تقع أسوان على نهر النيل في جنوب مصر.',
        ),
        _q(
          'hi2',
          'Where in Egypt is Aswan?',
          'أين تقع أسوان في مصر؟',
          [
            ['North', 'الشمال'],
            ['South', 'الجنوب'],
            ['Mediterranean coast', 'ساحل البحر المتوسط'],
            ['Sinai', 'سيناء'],
          ],
          1,
          'Aswan is in southern Egypt, in Upper Egypt.',
          'تقع أسوان في جنوب مصر، في صعيد مصر.',
        ),
        _q(
          'hi3',
          "What stone are Aswan's ancient quarries known for?",
          'بأي حجر تشتهر محاجر أسوان القديمة؟',
          [
            ['Marble', 'الرخام'],
            ['Basalt', 'البازلت'],
            ['Chalk', 'الطباشير'],
            ['Granite', 'الجرانيت'],
          ],
          3,
          "Aswan's granite quarries include the site of the Unfinished "
              'Obelisk.',
          'من محاجر الجرانيت في أسوان موقع المسلة الناقصة.',
        ),
      ],
    },
    {
      'id': 'nubian',
      'title_en': 'Nubian Culture',
      'title_ar': 'الثقافة النوبية',
      'subtitle_en': 'Living heritage along the Nile',
      'subtitle_ar': 'تراث حيّ على ضفاف النيل',
      'image': AppImages.nubianVillage,
      'minutes': 2,
      'difficulty': 'easy',
      'questions': [
        _q(
          'nu1',
          'Nubian village houses near Aswan are known for…',
          'تشتهر بيوت القرى النوبية قرب أسوان بـ…',
          [
            ['Bright colours and patterns', 'الألوان الزاهية والنقوش'],
            ['Glass walls', 'الجدران الزجاجية'],
            ['Being only grey', 'اللون الرمادي فقط'],
            ['Tall towers', 'الأبراج العالية'],
          ],
          0,
          'Painted walls, domes and patterns welcome visitors in villages '
              'such as Gharb Soheil.',
          'الجدران الملونة والقباب والنقوش ترحّب بالزائرين في قرى مثل غرب سهيل.',
        ),
        _q(
          'nu2',
          'Which museum in Aswan tells the story of Nubia?',
          'أي متحف في أسوان يروي حكاية النوبة؟',
          [
            ['The Louvre', 'اللوفر'],
            ['The Nubian Museum', 'متحف النوبة'],
            ['The British Museum', 'المتحف البريطاني'],
            ['The Met', 'متحف المتروبوليتان'],
          ],
          1,
          'The Nubian Museum opened in Aswan in 1997.',
          'افتُتح متحف النوبة في أسوان عام 1997.',
        ),
        _q(
          'nu3',
          'Many Nubian families had to move when which project was built?',
          'اضطرت عائلات نوبية كثيرة للرحيل عند بناء أي مشروع؟',
          [
            ['The Suez Canal', 'قناة السويس'],
            ['The Cairo Metro', 'مترو القاهرة'],
            ['The Aswan High Dam', 'السد العالي'],
            ['The Pyramids', 'الأهرامات'],
          ],
          2,
          'The High Dam, built in the 1960s, formed Lake Nasser, which flooded '
              'much of old Nubia.',
          'كوّن السد العالي، الذي بُني في الستينيات، بحيرة ناصر التي غمرت جزءًا '
              'كبيرًا من النوبة القديمة.',
        ),
      ],
    },
    {
      'id': 'landmarks',
      'title_en': 'Famous Landmarks',
      'title_ar': 'معالم شهيرة',
      'subtitle_en': "Get to know Aswan's destinations",
      'subtitle_ar': 'تعرّف إلى وجهات أسوان',
      'image': AppImages.onboardingPhilae,
      'minutes': 2,
      'difficulty': 'easy',
      'questions': [
        _q(
          'la1',
          'Philae Temple was moved to which island?',
          'إلى أي جزيرة نُقل معبد فيلة؟',
          [
            ['Elephantine', 'الفنتين'],
            ['Agilkia', 'أجيليكا'],
            ['Sehel', 'سهيل'],
            ["Kitchener's Island", 'جزيرة النباتات'],
          ],
          1,
          'A UNESCO campaign moved it to Agilkia to save it from the rising '
              'water.',
          'نقلته حملة لليونسكو إلى جزيرة أجيليكا لإنقاذه من ارتفاع المياه.',
        ),
        _q(
          'la2',
          'Which pharaoh built the great temples of Abu Simbel?',
          'أي فرعون بنى معابد أبو سمبل الكبرى؟',
          [
            ['Tutankhamun', 'توت عنخ آمون'],
            ['Khufu', 'خوفو'],
            ['Akhenaten', 'أخناتون'],
            ['Ramesses II', 'رمسيس الثاني'],
          ],
          3,
          'Ramesses II built them; they were also moved in the 1960s.',
          'بناها رمسيس الثاني، ونُقلت هي الأخرى في الستينيات.',
        ),
        _q(
          'la3',
          'Where does the Unfinished Obelisk lie?',
          'أين توجد المسلة الناقصة؟',
          [
            ['In an ancient granite quarry', 'في محجر جرانيت قديم'],
            ['In a temple courtyard', 'في فناء معبد'],
            ['On the Nile riverbed', 'في قاع النيل'],
            ['In a museum hall', 'في قاعة متحف'],
          ],
          0,
          'It cracked while being carved, so it was left in the quarry.',
          'تشققت أثناء نحتها، فتُركت في المحجر.',
        ),
      ],
    },
    {
      'id': 'nature',
      'title_en': 'The Nile & nature',
      'title_ar': 'النيل والطبيعة',
      'subtitle_en': 'Islands, sails and desert light',
      'subtitle_ar': 'جزر وأشرعة وضوء الصحراء',
      'image': AppImages.onboardingNile,
      'minutes': 2,
      'difficulty': 'easy',
      'questions': [
        _q(
          'na1',
          'Which sailing boat is a classic sight on the Nile at Aswan?',
          'أي مركب شراعي من المشاهد المعتادة على النيل في أسوان؟',
          [
            ['The gondola', 'الجندول'],
            ['The felucca', 'الفلوكة'],
            ['The junk', 'الجنك'],
            ['The kayak', 'الكاياك'],
          ],
          1,
          'Feluccas, with their triangular sails, still carry visitors '
              'between the islands.',
          'ما زالت الفلوكة بشراعها المثلث تنقل الزائرين بين الجزر.',
        ),
        _q(
          'na2',
          "Kitchener's Island is best known for its…",
          'تشتهر جزيرة النباتات بـ…',
          [
            ['Botanical garden', 'حديقتها النباتية'],
            ['Car factory', 'مصنع السيارات'],
            ['Ski slope', 'منحدر التزلج'],
            ['Airport', 'المطار'],
          ],
          0,
          'The island is a botanical garden with plants from many countries.',
          'الجزيرة حديقة نباتية فيها نباتات من بلاد كثيرة.',
        ),
        _q(
          'na3',
          "What is Aswan's climate like most of the year?",
          'كيف هو مناخ أسوان معظم أيام السنة؟',
          [
            ['Rainy', 'ممطر'],
            ['Snowy', 'ثلجي'],
            ['Hot and dry', 'حار وجاف'],
            ['Humid and tropical', 'رطب واستوائي'],
          ],
          2,
          'Aswan is one of the sunniest and driest places on Earth.',
          'أسوان من أكثر الأماكن شمسًا وجفافًا في العالم.',
        ),
      ],
    },
    {
      'id': 'local_life',
      'title_en': 'Local life & respect',
      'title_ar': 'الحياة المحلية والاحترام',
      'subtitle_en': 'Small habits that open doors',
      'subtitle_ar': 'عادات بسيطة تفتح الأبواب',
      'image': AppImages.onboardingMarket,
      'minutes': 2,
      'difficulty': 'easy',
      'questions': [
        _q(
          'lo1',
          'Before taking a photo of someone in a village, you should…',
          'قبل تصوير شخص في القرية، عليك أن…',
          [
            ['Ask them first', 'تستأذنه أولًا'],
            ['Use a strong flash', 'تستخدم فلاشًا قويًا'],
            ['Photograph quickly', 'تصوّر بسرعة'],
            ['Hide the camera', 'تخفي الكاميرا'],
          ],
          0,
          'Asking first is respectful, and most people will gladly say yes.',
          'الاستئذان احترام، ومعظم الناس يوافقون بكل سرور.',
        ),
        _q(
          'lo2',
          'When visiting a mosque, it is polite to…',
          'عند زيارة مسجد، من اللائق أن…',
          [
            ['Keep your shoes on', 'تبقي حذاءك'],
            [
              'Dress modestly and take off your shoes',
              'ترتدي ملابس محتشمة وتخلع حذاءك',
            ],
            [
              'Visit during prayer with a tour',
              'تزوره أثناء الصلاة مع مجموعة سياحية',
            ],
            ['Eat inside', 'تأكل بداخله'],
          ],
          1,
          'Modest clothes and no shoes inside show respect for the place.',
          'الملابس المحتشمة وخلع الحذاء يُظهران الاحترام للمكان.',
        ),
        _q(
          'lo3',
          'Which drink are visitors often offered as a welcome?',
          'أي مشروب يُقدَّم غالبًا للزائرين ترحيبًا بهم؟',
          [
            ['Hot chocolate', 'الشوكولاتة الساخنة'],
            ['Iced coffee', 'القهوة المثلجة'],
            ['Tea or karkadeh (hibiscus)', 'الشاي أو الكركديه'],
            ['Lemonade only', 'الليمون فقط'],
          ],
          2,
          'Tea and karkadeh, hot or cold, are common ways to welcome a guest.',
          'الشاي والكركديه، ساخنًا أو باردًا، من طرق الترحيب المعتادة بالضيف.',
        ),
      ],
    },
  ];

  Map<String, dynamic> _find(String id) {
    final quiz = _quizzes.where((q) => q['id'] == id).firstOrNull;
    if (quiz == null) {
      throw const AppException(
        code: ErrorCodes.quizNotFound,
        message: 'Quiz not found',
        statusCode: 404,
      );
    }
    return quiz;
  }

  List<Map<String, dynamic>> _questions(Map<String, dynamic> quiz) =>
      (quiz['questions'] as List).cast<Map<String, dynamic>>();

  Map<String, dynamic> _public(Map<String, dynamic> quiz) {
    final count = _questions(quiz).length;
    return {
      for (final e in quiz.entries)
        if (e.key != 'questions') e.key: e.value,
      'question_count': count,
      'max_xp': count * xpPerAnswer,
      'is_featured': quiz['is_featured'] ?? false,
      'best_correct': _best[quiz['id']],
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getQuizzes() async {
    await _wait();
    return [for (final q in _quizzes) _public(q)];
  }

  @override
  Future<Map<String, dynamic>> getSummary() async {
    await _wait();
    var bestCorrect = 0;
    var bestTotal = 3;
    for (final q in _quizzes) {
      final best = _best[q['id']];
      if (best != null && best >= bestCorrect) {
        bestCorrect = best;
        bestTotal = _questions(q).length;
      }
    }
    return {
      'completed': _best.length,
      'total': _quizzes.length,
      'points_earned': _best.values.fold(0, (a, b) => a + b * xpPerAnswer),
      'best_correct': bestCorrect,
      'best_total': bestTotal,
      'recent': _recent.take(3).toList(),
    };
  }

  @override
  Future<Map<String, dynamic>> getQuiz(String id) async {
    await _wait();
    final quiz = _find(id);
    return {
      ..._public(quiz),
      'questions': [
        for (final q in _questions(quiz))
          {
            for (final e in q.entries)
              if (!e.key.startsWith('_')) e.key: e.value,
          },
      ],
    };
  }

  Map<String, dynamic> _question(Map<String, dynamic> quiz, String id) {
    final q = _questions(quiz).where((q) => q['id'] == id).firstOrNull;
    if (q == null) {
      throw const AppException(
        code: ErrorCodes.validation,
        message: 'Unknown question',
        statusCode: 422,
        details: {'question_id': 'INVALID'},
      );
    }
    return q;
  }

  void _checkOption(Map<String, dynamic> question, String optionId) {
    final ok = (question['options'] as List).any((o) => o['id'] == optionId);
    if (!ok) {
      throw const AppException(
        code: ErrorCodes.validation,
        message: 'Unknown option',
        statusCode: 422,
        details: {'option_id': 'INVALID'},
      );
    }
  }

  @override
  Future<Map<String, dynamic>> check(
    String quizId, {
    required String questionId,
    required String optionId,
  }) async {
    await _wait();
    final question = _question(_find(quizId), questionId);
    _checkOption(question, optionId);
    return {
      'question_id': questionId,
      'is_correct': question['_right'] == optionId,
      'correct_option_id': question['_right'],
      'explanation_en': question['_why_en'],
      'explanation_ar': question['_why_ar'],
    };
  }

  @override
  Future<Map<String, dynamic>> submit(
    String quizId,
    List<Map<String, String>> answers,
  ) async {
    await _wait();
    final quiz = _find(quizId);
    final questions = _questions(quiz);
    final byQuestion = {for (final a in answers) a['question_id']: a};
    if (byQuestion.length != questions.length ||
        questions.any((q) => !byQuestion.containsKey(q['id']))) {
      throw const AppException(
        code: ErrorCodes.validation,
        message: 'Every question needs one answer',
        statusCode: 422,
        details: {'answers': 'INCOMPLETE'},
      );
    }
    var correct = 0;
    for (final q in questions) {
      final chosen = byQuestion[q['id']]!['option_id']!;
      _checkOption(q, chosen);
      if (q['_right'] == chosen) correct++;
    }
    final previous = _best[quizId];
    final isNewBest = previous == null || correct > previous;
    final awarded = isNewBest ? (correct - (previous ?? 0)) * xpPerAnswer : 0;
    if (isNewBest) _best[quizId] = correct;
    _recent.insert(0, {
      'quiz_id': quizId,
      'title_en': quiz['title_en'],
      'title_ar': quiz['title_ar'],
      'correct': correct,
      'total': questions.length,
      'finished_at': _now().toUtc().toIso8601String(),
    });
    return {
      'correct': correct,
      'total': questions.length,
      'score_xp': correct * xpPerAnswer,
      'xp_awarded': awarded,
      'best_correct': _best[quizId],
      'is_new_best': isNewBest && correct > 0,
    };
  }
}
