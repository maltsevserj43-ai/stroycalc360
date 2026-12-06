import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../storage.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isPro = false;
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _siteCtrl = TextEditingController();
  
  // ⚠️ ЗАМЕНИ НА СВОЮ ПОЧТУ!
  final String myEmail = 'StroyCalc360@mail.ru'; 

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() async {
    final p = await Storage.getIsPro();
    final comp = await Storage.getCompanyProfile();
    if (mounted) {
      setState(() {
        _isPro = p;
        _nameCtrl.text = comp['name'] ?? '';
        _phoneCtrl.text = comp['phone'] ?? '';
        _emailCtrl.text = comp['email'] ?? '';
        _siteCtrl.text = comp['site'] ?? '';
      });
    }
  }

  Future<void> _saveProfile() async {
    await Storage.saveCompanyProfile(_nameCtrl.text, _phoneCtrl.text, _emailCtrl.text, _siteCtrl.text);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Реквизиты сохранены!')));
    }
  }

  Future<void> _showFeedbackDialog() async {
    final feedbackCtrl = TextEditingController();
    final contactCtrl = TextEditingController(text: _emailCtrl.text); 
    final daysPassed = await Storage.getDaysPassed();
    final isPro = await Storage.getIsPro();

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Обратная связь'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Уважаемый мастер! Нам очень важна ваша обратная связь.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: contactCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Ваш email или телефон (для ответа)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: feedbackCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Ваш отзыв или предложение',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Куда отправить? (Письмо уйдет на $myEmail)',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 4),
              const Text(
                'Примечание: если вы не вошли в свой почтовый ящик, сайт сначала попросит вас авторизоваться, а затем откроет форму письма.',
                style: TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade50, foregroundColor: Colors.blue.shade900),
                      onPressed: () async {
                        final text = 'Отзыв: ${feedbackCtrl.text}\nКонтакт для связи: ${contactCtrl.text}\n---\nУстановлено: $daysPassed дн. назад\nPro: $isPro';
                        final url = Uri.parse('https://e.mail.ru/compose/?to=$myEmail&subject=Отзыв&body=${Uri.encodeComponent(text)}');
                        if (!await launchUrl(url)) {
                          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Не удалось открыть браузер')));
                        }
                      },
                      child: const Text('Mail.ru'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade50, foregroundColor: Colors.red.shade900),
                      onPressed: () async {
                        final text = 'Отзыв: ${feedbackCtrl.text}\nКонтакт для связи: ${contactCtrl.text}\n---\nУстановлено: $daysPassed дн. назад\nPro: $isPro';
                        final url = Uri.parse('https://mail.yandex.ru/compose?to=$myEmail&subject=Отзыв&body=${Uri.encodeComponent(text)}');
                        if (!await launchUrl(url)) {
                          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Не удалось открыть браузер')));
                        }
                      },
                      child: const Text('Яндекс'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade50, foregroundColor: Colors.green.shade900),
                  onPressed: () async {
                    final text = 'Отзыв: ${feedbackCtrl.text}\nКонтакт для связи: ${contactCtrl.text}\n---\nУстановлено: $daysPassed дн. назад\nPro: $isPro';
                    final url = Uri.parse('https://mail.google.com/mail/?view=cm&fs=1&to=$myEmail&su=Отзыв&body=${Uri.encodeComponent(text)}');
                    if (!await launchUrl(url)) {
                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Не удалось открыть браузер')));
                    }
                  },
                  child: const Text('Gmail'),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.copy),
            label: const Text('Скопировать текст'),
            onPressed: () async {
              final text = 'Отзыв: ${feedbackCtrl.text}\nКонтакт для связи: ${contactCtrl.text}\n---\nУстановлено: $daysPassed дн. назад\nPro: $isPro';
              await Clipboard.setData(ClipboardData(text: text));
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Текст скопирован!')));
            },
          ),
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Закрыть', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListTile(
              leading: const Icon(Icons.star, color: Colors.orange, size: 30),
              title: const Text('Pro-версия', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(_isPro ? 'Активна (Спасибо!)' : 'Не активна'),
              trailing: Switch(
                value: _isPro,
                activeColor: Colors.green,
                onChanged: (val) async {
                  await Storage.setIsPro(val);
                  setState(() => _isPro = val);
                },
              ),
            ),
          ),
          const SizedBox(height: 20),
          
          const Text('Мои реквизиты (для КП)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Название компании / ИП', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'Телефон', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: _siteCtrl, decoration: const InputDecoration(labelText: 'Сайт / Соцсети', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            onPressed: _saveProfile,
            icon: const Icon(Icons.save),
            label: const Text('Сохранить реквизиты'),
          ),

          const SizedBox(height: 30),
          const Text('Резервное копирование', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          
          // КАРТОЧКА СОХРАНЕНИЯ (С ПОДСКАЗКОЙ)
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListTile(
              leading: const Icon(Icons.backup, color: Colors.green),
              title: const Text('Сохранить резервную копию', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Скопируйте код или отправьте на почту'),
              onTap: () async {
                final data = await Storage.exportAllData();
                if (!context.mounted) return;
                showDialog(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Резервная копия'),
                    content: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
                            child: const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.info_outline, color: Colors.blue, size: 20),
                                    SizedBox(width: 8),
                                    Text('Что делать с этим кодом?', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                                  ],
                                ),
                                SizedBox(height: 6),
                                Text('1. Нажмите «Скопировать» (или «На почту»).', style: TextStyle(fontSize: 12)),
                                Text('2. Сохраните код в надежном месте (например, отправьте себе в Telegram «Избранное» или в Заметки).', style: TextStyle(fontSize: 12)),
                                Text('3. При смене телефона вставьте его в разделе «Восстановить из копии».', style: TextStyle(fontSize: 12)),
                                SizedBox(height: 6),
                                Text('⚠️ Никому не отправляйте этот код!', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.red)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 15),
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: SelectableText(data, style: const TextStyle(fontSize: 10, color: Colors.black54)),
                          ),
                        ],
                      ),
                    ),
                    actions: [
                      TextButton.icon(
                        icon: const Icon(Icons.copy),
                        label: const Text('Скопировать'),
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: data));
                          if (c.mounted) {
                            ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Код скопирован в буфер обмена!')));
                          }
                        },
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.email),
                        label: const Text('На почту'),
                        onPressed: () async {
                          final Uri emailLaunchUri = Uri(
                            scheme: 'mailto',
                            path: myEmail,
                            query: Uri(queryParameters: {
                              'subject': 'Резервная копия СтройКальк360',
                              'body': data,
                            }).query,
                          );
                          try {
                            await launchUrl(emailLaunchUri);
                          } catch (e) {
                            if (c.mounted) {
                              ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Не удалось открыть почту. Используйте кнопку "Скопировать".')));
                            }
                          }
                        },
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(c),
                        child: const Text('Закрыть'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          
          // КАРТОЧКА ВОССТАНОВЛЕНИЯ
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListTile(
              leading: const Icon(Icons.restore, color: Colors.orange),
              title: const Text('Восстановить из копии', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Вставьте код для восстановления'),
              onTap: () {
                final ctrl = TextEditingController();
                showDialog(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Вставьте код копии'),
                    content: TextField(controller: ctrl, maxLines: 5, decoration: const InputDecoration(border: OutlineInputBorder())),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(c), child: const Text('Отмена')),
                      ElevatedButton(
                        onPressed: () async {
                          final ok = await Storage.importAllData(ctrl.text);
                          if (context.mounted) {
                            Navigator.pop(c);
                            if (ok) {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Данные восстановлены!')));
                              _load();
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ошибка: неверный код')));
                            }
                          }
                        },
                        child: const Text('Восстановить'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          
          const SizedBox(height: 30),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListTile(
              leading: const Icon(Icons.support_agent, color: Colors.blue, size: 30),
              title: const Text('Обратная связь', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Напишите нам, если есть идеи или нашли ошибку'),
              onTap: _showFeedbackDialog,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Версия 1.0.0 (Бета).\nВ период тестирования все функции доступны бесплатно.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
        ],
      ),
    );
  }
}