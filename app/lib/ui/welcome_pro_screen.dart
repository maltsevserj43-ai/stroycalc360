import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils.dart';

class WelcomeProScreen extends StatelessWidget {
  final VoidCallback onDone;
  const WelcomeProScreen({super.key, required this.onDone});

  Future<void> _markShown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('welcome_shown', true);
  }

  @override
  Widget build(BuildContext context) {
    final secondary = adaptSecondaryText(context);
    final orangeOn = adaptOnTint(context, Colors.orange);
    final orangeBg = adaptTint(context, Colors.orange);
    final orangeBorder = adaptTintBorder(context, Colors.orange);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.construction, size: 64, color: Colors.blue),
            const SizedBox(height: 16),
            const Text('Добро пожаловать в СтройКальк360',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('Рабочее место прораба: расчёты, сметы, договоры, акты, поставки.',
                style: TextStyle(color: secondary), textAlign: TextAlign.center),
            const SizedBox(height: 24),
            const Text('Вам доступно 30 дней Pro бесплатно:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            const ListTile(leading: Icon(Icons.history), title: Text('Версии смет'), subtitle: Text('Каждая правка сохраняется как новая версия')),
            const ListTile(leading: Icon(Icons.description_outlined), title: Text('Договор подряда'), subtitle: Text('С приложением-сметой и реквизитами')),
            const ListTile(leading: Icon(Icons.assignment_turned_in_outlined), title: Text('Акт КС-2'), subtitle: Text('Выбор работ, статус, скан подписанного акта')),
            const ListTile(leading: Icon(Icons.layers), title: Text('Раскрой'), subtitle: Text('Плитка и ламинат: схема, % отходов')),
            const ListTile(leading: Icon(Icons.description), title: Text('Шаблоны проектов'), subtitle: Text('Гараж, хозблок, садовый дом и свои')),
            const ListTile(leading: Icon(Icons.photo_camera_outlined), title: Text('Фото этапов'), subtitle: Text('До/после для заказчика')),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: orangeBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: orangeBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(Icons.info_outline, color: orangeOn),
                    const SizedBox(width: 8),
                    Text('Что будет после 30 дней', style: TextStyle(fontWeight: FontWeight.bold, color: orangeOn)),
                  ]),
                  const SizedBox(height: 8),
                  Text(
                    'Бесплатно навсегда останутся: калькуляторы, ручное редактирование сметы, PDF КП и Заявка, реквизиты, карта.',
                    style: TextStyle(fontSize: 12, color: orangeOn),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pro-функции (версии смет, договор, акты, раскрой, шаблоны, фото этапов) станут недоступны. Вы сможете продлить доступ за 100 ₽ на 2 недели или оформить подписку.',
                    style: TextStyle(fontSize: 12, color: orangeOn),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () async {
                await _markShown();
                onDone();
              },
              child: const Text('Начать работу'),
            ),
          ],
        ),
      ),
    );
  }
}