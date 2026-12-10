import 'package:flutter_test/flutter_test.dart';
import 'package:app/ai_memory.dart';

void main() {
  test('بيتعلم من كلام المستخدم', () {
    final m = AiMemory();
    expect(m.learn('انا في تانية بكالوريا مسار هندسة وعلوم الحاسب'), isTrue);
    expect(m.facts['system'], 'بكالوريا');
    expect(m.facts['grade'], 'التاني');
    expect(m.facts['track'], isNotNull);

    m.learn('بذاكر رياضيات وفيزياء كل يوم');
    expect(m.facts.keys.any((k) => k.startsWith('subject:')), isTrue);

    m.learn('عايز أجيب مجموع عالي السنة دي');
    expect(m.facts['goal'], isNotNull);

    final b = m.block();
    expect(b.contains('بكالوريا'), isTrue);
    expect(b.contains('الصف التاني'), isTrue);

    // نفس المعلومة مرتين مش بتتكرر
    final before = m.facts.length;
    m.learn('انا في تانية بكالوريا');
    expect(m.facts.length, lessThanOrEqualTo(before + 1));
  });

  test('الرسالة الفاضية مش بتضيف حاجة', () {
    final m = AiMemory();
    expect(m.learn('   '), isFalse);
    expect(m.isEmpty, isTrue);
    expect(m.block(), '');
  });
}
