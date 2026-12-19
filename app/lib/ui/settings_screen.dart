import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../main.dart';
import '../storage.dart';
import '../utils.dart';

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
  final _innCtrl = TextEditingController();
  final _ogrnCtrl = TextEditingController();
  final _legalAddressCtrl = TextEditingController();
  final _bankCtrl = TextEditingController();
  final _bikCtrl = TextEditingController();
  final _rsCtrl = TextEditingController();
  final _ksCtrl = TextEditingController();

  String? _customLogoPath;
  String? _logoPreset;

  final String myEmail = 'StroyCalc360@mail.ru';

  static const Map<String, IconData> _logoPresets = {
    'home': Icons.home,
    'roof': Icons.roofing,
    'foundation': Icons.foundation,
    'construction': Icons.construction,
    'handyman': Icons.handyman,
    'grid': Icons.grid_on,
    'paint': Icons.format_paint,
    'layers': Icons.layers,
    'carpenter': Icons.carpenter,
    'park': Icons.park,
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await Storage.getIsPro();
    final comp = await Storage.getCompanyProfile();
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _isPro = p;
        _nameCtrl.text = comp['name'] ?? '';
        _phoneCtrl.text = comp['phone'] ?? '';
        _emailCtrl.text = comp['email'] ?? '';
        _siteCtrl.text = comp['site'] ?? '';
        _innCtrl.text = comp['inn'] ?? '';
        _ogrnCtrl.text = comp['ogrn'] ?? '';
        _legalAddressCtrl.text = comp['legal_address'] ?? '';
        _bankCtrl.text = comp['bank'] ?? '';
        _bikCtrl.text = comp['bik'] ?? '';
        _rsCtrl.text = comp['rs'] ?? '';
        _ksCtrl.text = comp['ks'] ?? '';
        _customLogoPath = prefs.getString('custom_logo_path');
        _logoPreset = prefs.getString('logo_preset');
      });
    }
  }

  Future<void> _saveProfile() async {
    await Storage.saveCompanyProfile(
      _nameCtrl.text,
      _phoneCtrl.text,
      _emailCtrl.text,
      _siteCtrl.text,
      inn: _innCtrl.text,
      ogrn: _ogrnCtrl.text,
      legalAddress: _legalAddressCtrl.text,
      bank: _bankCtrl.text,
      bik: _bikCtrl.text,
      rs: _rsCtrl.text,
      ks: _ksCtrl.text,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Реквизиты сохранены!')));
    }
  }

  Future<void> _setTheme(ThemeMode mode) async {
    await saveThemeMode(mode);
    if (mounted) setState(() {});
  }

  bool _hasCustomLogo() => _customLogoPath != null && File(_customLogoPath!).existsSync();

  Future<void> _pickLogo() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1024);
      if (picked == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final ext = picked.path.split('.').last;
      final newPath = '${dir.path}/custom_logo.$ext';
      await File(picked.path).copy(newPath);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('custom_logo_path', newPath);
      await prefs.remove('logo_preset');
      if (mounted) {
        setState(() {
          _customLogoPath = newPath;
          _logoPreset = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Не удалось выбрать логотип: $e')));
      }
    }
  }

  Future<void> _removeCustomLogo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('custom_logo_path');
    if (mounted) setState(() => _customLogoPath = null);
  }

  Future<void> _selectPreset(String id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('custom_logo_path');
    await prefs.setString('logo_preset', id);
    if (mounted) {
      setState(() {
        _customLogoPath = null;
        _logoPreset = id;
      });
    }
  }

  Future<void> _selectNoLogo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('custom_logo_path');
    await prefs.remove('logo_preset');
    if (mounted) {
      setState(() {
        _customLogoPath = null;
        _logoPreset = null;
      });
    }
  }

  // ===== ОБРАТНАЯ СВЯЗЬ =====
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
              const Text('Уважаемый мастер! Нам очень важна ваша обратная связь.', style: TextStyle(fontSize: 13)),
              const SizedBox(height: 12),
              TextField(
                controller: contactCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Ваш email или телефон (для ответа)', border: OutlineInputBorder(), isDense: true),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: feedbackCtrl,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Ваш отзыв или предложение', border: OutlineInputBorder(), alignLabelWithHint: true),
              ),
              const SizedBox(height: 16),
              Text('Куда отправить? (Письмо уйдет на $myEmail)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: adaptSecondaryText(c))),
              const SizedBox(height: 4),
              Text(
                'Примечание: если вы не вошли в почтовый ящик, сайт сначала попросит авторизоваться, а затем откроет форму письма.',
                style: TextStyle(fontSize: 11, color: adaptSecondaryText(c), fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: adaptTint(c, Colors.blue),
                      foregroundColor: adaptOnTint(c, Colors.blue),
                    ),
                    onPressed: () async {
                      final text = 'Отзыв: ${feedbackCtrl.text}\nКонтакт: ${contactCtrl.text}\n---\nУстановлено: $daysPassed дн. назад\nPro: $isPro';
                      final url = Uri.parse('https://e.mail.ru/compose/?to=$myEmail&subject=Отзыв&body=${Uri.encodeComponent(text)}');
                      if (!await launchUrl(url)) {
                        if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Не удалось открыть браузер')));
                      }
                    },
                    child: const Text('Mail.ru'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: adaptTint(c, Colors.red),
                      foregroundColor: adaptOnTint(c, Colors.red),
                    ),
                    onPressed: () async {
                      final text = 'Отзыв: ${feedbackCtrl.text}\nКонтакт: ${contactCtrl.text}\n---\nУстановлено: $daysPassed дн. назад\nPro: $isPro';
                      final url = Uri.parse('https://mail.yandex.ru/compose?to=$myEmail&subject=Отзыв&body=${Uri.encodeComponent(text)}');
                      if (!await launchUrl(url)) {
                        if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Не удалось открыть браузер')));
                      }
                    },
                    child: const Text('Яндекс'),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: adaptTint(c, Colors.green),
                    foregroundColor: adaptOnTint(c, Colors.green),
                  ),
                  onPressed: () async {
                    final text = 'Отзыв: ${feedbackCtrl.text}\nКонтакт: ${contactCtrl.text}\n---\nУстановлено: $daysPassed дн. назад\nPro: $isPro';
                    final url = Uri.parse('https://mail.google.com/mail/?view=cm&fs=1&to=$myEmail&su=Отзыв&body=${Uri.encodeComponent(text)}');
                    if (!await launchUrl(url)) {
                      if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Не удалось открыть браузер')));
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
              final text = 'Отзыв: ${feedbackCtrl.text}\nКонтакт: ${contactCtrl.text}\n---\nУстановлено: $daysPassed дн. назад\nPro: $isPro';
              await Clipboard.setData(ClipboardData(text: text));
              if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Текст скопирован!')));
            },
          ),
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Закрыть', style: TextStyle(color: Colors.grey))),
        ],
      ),
    );
  }

  // ===== CSV ПРАЙСЫ (Pro) =====
  Future<void> _exportPricesCsv() async {
    if (!_isPro) { _showProRequired(); return; }
    final markup = await Storage.getMarkup();
    final prices = await Storage.getMaterialPrices();
    final works = await Storage.getWorks();
    final buf = StringBuffer();
    buf.writeln('#MARKUP;${markup.toStringAsFixed(2)}');
    prices.forEach((name, price) => buf.writeln('#MATERIAL;$name;${price.toStringAsFixed(2)}'));
    works.forEach((name, data) {
      final p = (data['price'] as num?)?.toDouble() ?? 0;
      final q = (data['qty'] as num?)?.toDouble() ?? 1;
      buf.writeln('#WORK;$name;${p.toStringAsFixed(2)};${q.toStringAsFixed(2)}');
    });
    final csv = buf.toString();
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Прайс выгружен'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('CSV-текст скопирован в буфер обмена. Вставьте его в файл .csv или в Excel (разделитель — «;»).'),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: adaptNeutralBg(c),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: adaptNeutralBorder(c)),
                ),
                child: SelectableText(csv, style: TextStyle(fontSize: 11, color: adaptNeutralFg(c))),
              ),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Закрыть'))],
      ),
    );
  }

  Future<void> _importPricesCsv() async {
    if (!_isPro) { _showProRequired(); return; }
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Импорт прайса (CSV)'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Вставьте CSV-текст из файла (формат: #MARKUP;20, #MATERIAL;Название;Цена, #WORK;Название;Цена;Кол-во).'),
              const SizedBox(height: 10),
              TextField(controller: ctrl, maxLines: 6, decoration: const InputDecoration(border: OutlineInputBorder())),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
          ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Загрузить')),
        ],
      ),
    );
    if (ok != true) return;

    double? markup;
    final prices = <String, double>{};
    final works = <String, dynamic>{};
    for (var raw in ctrl.text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('#MARKUP;')) {
        final parts = line.split(';');
        if (parts.length >= 2) markup = double.tryParse(parts[1].replaceAll(',', '.'));
      } else if (line.startsWith('#MATERIAL;')) {
        final parts = line.split(';');
        if (parts.length >= 3) {
          final name = parts.sublist(1, parts.length - 1).join(';');
          final price = double.tryParse(parts.last.replaceAll(',', '.'));
          if (price != null) prices[name] = price;
        }
      } else if (line.startsWith('#WORK;')) {
        final parts = line.split(';');
        if (parts.length >= 4) {
          final name = parts.sublist(1, parts.length - 2).join(';');
          final price = double.tryParse(parts[parts.length - 2].replaceAll(',', '.')) ?? 0;
          final qty = double.tryParse(parts[parts.length - 1].replaceAll(',', '.')) ?? 1;
          works[name] = {'price': price, 'qty': qty};
        }
      }
    }
    if (markup != null) await Storage.saveMarkup(markup);
    if (prices.isNotEmpty) await Storage.saveMaterialPrices(prices);
    if (works.isNotEmpty) await Storage.saveWorks(works);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Прайс загружен!')));
      _load();
    }
  }

  void _showProRequired() {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Доступно в Pro'),
        content: const Text('Экспорт и импорт прайсов доступны в Pro-версии. Включите Pro-переключатель выше.'),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Понятно'))],
      ),
    );
  }

  // ===== РЕЗЕРВНАЯ КОПИЯ =====
  Future<void> _backupAll() async {
    final data = await Storage.exportAllData();
    if (!mounted) return;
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
                  color: adaptTint(c, Colors.blue),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: adaptTintBorder(c, Colors.blue)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(Icons.info_outline, color: adaptOnTint(c, Colors.blue), size: 20),
                      const SizedBox(width: 8),
                      Text('Что делать с этим кодом?',
                          style: TextStyle(fontWeight: FontWeight.bold, color: adaptOnTint(c, Colors.blue))),
                    ]),
                    const SizedBox(height: 6),
                    const Text('1. Нажмите «Скопировать».', style: TextStyle(fontSize: 12)),
                    const Text('2. Сохраните код в надёжном месте (Telegram «Избранное», Заметки).', style: TextStyle(fontSize: 12)),
                    const Text('3. При смене телефона вставьте его в «Восстановить из копии».', style: TextStyle(fontSize: 12)),
                    const SizedBox(height: 6),
                    Text('⚠️ Никому не отправляйте этот код!',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: adaptOnTint(c, Colors.red))),
                  ],
                ),
              ),
              const SizedBox(height: 15),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: adaptNeutralBg(c),
                  border: Border.all(color: adaptNeutralBorder(c)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(data, style: TextStyle(fontSize: 10, color: adaptNeutralFg(c))),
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
              if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('Код скопирован в буфер обмена!')));
            },
          ),
          TextButton.icon(
            icon: const Icon(Icons.email),
            label: const Text('На почту'),
            onPressed: () async {
              final Uri emailLaunchUri = Uri(
                scheme: 'mailto',
                path: myEmail,
                query: Uri(queryParameters: {'subject': 'Резервная копия СтройКальк360', 'body': data}).query,
              );
              try {
                await launchUrl(emailLaunchUri);
              } catch (e) {
                if (c.mounted) {
                  ScaffoldMessenger.of(c).showSnackBar(
                    const SnackBar(content: Text('Не удалось открыть почту. Используйте «Скопировать».')),
                  );
                }
              }
            },
          ),
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Закрыть')),
        ],
      ),
    );
  }

  Future<void> _restoreAll() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Вставьте код копии'),
        content: TextField(controller: ctrl, maxLines: 5, decoration: const InputDecoration(border: OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Отмена')),
          ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Восстановить')),
        ],
      ),
    );
    if (ok == true) {
      final success = await Storage.importAllData(ctrl.text);
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Данные восстановлены!')));
          _load();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ошибка: неверный код')));
        }
      }
    }
  }

  Widget _logoPreview(BuildContext context) {
    if (_hasCustomLogo()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(File(_customLogoPath!), fit: BoxFit.contain),
      );
    }
    if (_logoPreset != null) {
      return Icon(_logoPresets[_logoPreset] ?? Icons.image, size: 36, color: adaptOnTint(context, Colors.blue));
    }
    return Icon(Icons.image_outlined, size: 36, color: adaptNeutralFg(context));
  }

  @override
  Widget build(BuildContext context) {
    final secondary = adaptSecondaryText(context);
    final selectedPreset = (_customLogoPath == null || !_hasCustomLogo()) ? _logoPreset : null;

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
          const Text('Оформление', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.system, label: Text('Система')),
                  ButtonSegment(value: ThemeMode.light, label: Text('Светлая')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Тёмная')),
                ],
                selected: {themeModeNotifier.value},
                onSelectionChanged: (s) => _setTheme(s.first),
              ),
            ),
          ),

          const SizedBox(height: 20),
          const Text('Мои реквизиты (для КП и договора)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Название компании / ИП', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: _phoneCtrl, decoration: const InputDecoration(labelText: 'Телефон', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: _siteCtrl, decoration: const InputDecoration(labelText: 'Сайт / Соцсети', border: OutlineInputBorder())),
          const SizedBox(height: 16),
          Text('Реквизиты для договора', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: secondary)),
          const SizedBox(height: 8),
          TextField(controller: _innCtrl, decoration: const InputDecoration(labelText: 'ИНН', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          TextField(controller: _ogrnCtrl, decoration: const InputDecoration(labelText: 'ОГРН / ОГРНИП', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          TextField(controller: _legalAddressCtrl, decoration: const InputDecoration(labelText: 'Юридический адрес', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          TextField(controller: _bankCtrl, decoration: const InputDecoration(labelText: 'Банк', border: OutlineInputBorder())),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: TextField(controller: _bikCtrl, decoration: const InputDecoration(labelText: 'БИК', border: OutlineInputBorder()))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _rsCtrl, decoration: const InputDecoration(labelText: 'Р/с', border: OutlineInputBorder()))),
            const SizedBox(width: 8),
            Expanded(child: TextField(controller: _ksCtrl, decoration: const InputDecoration(labelText: 'К/с', border: OutlineInputBorder()))),
          ]),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            onPressed: _saveProfile,
            icon: const Icon(Icons.save),
            label: const Text('Сохранить реквизиты'),
          ),

          const SizedBox(height: 20),
          const Text('Логотип для КП', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            'Ставится только в шапку КП (крупнее). В договоре, акте и заявке — без логотипа. Если не выбран — логотипа в КП нет.',
            style: TextStyle(fontSize: 12, color: secondary),
          ),
          const SizedBox(height: 10),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: adaptNeutralBg(context),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: adaptNeutralBorder(context)),
                      ),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(6),
                      child: _logoPreview(context),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _pickLogo,
                            icon: const Icon(Icons.photo_library_outlined),
                            label: Text(_hasCustomLogo() ? 'Заменить свой логотип' : 'Выбрать свой логотип'),
                          ),
                          if (_hasCustomLogo())
                            TextButton.icon(
                              onPressed: _removeCustomLogo,
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              label: const Text('Удалить свой логотип', style: TextStyle(color: Colors.red)),
                            ),
                          TextButton.icon(
                            onPressed: _selectNoLogo,
                            icon: const Icon(Icons.block, size: 18, color: Colors.grey),
                            label: const Text('Без логотипа', style: TextStyle(color: Colors.grey)),
                          ),
                        ],
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  Text('Или выберите одну из 10 иконок:', style: TextStyle(fontSize: 13, color: secondary)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _logoPresets.entries.map((e) {
                      final selected = selectedPreset == e.key;
                      return Tooltip(
                        message: e.key,
                        child: GestureDetector(
                          onTap: () => _selectPreset(e.key),
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: selected ? adaptTint(context, Colors.blue) : adaptNeutralBg(context),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected ? adaptTintBorder(context, Colors.blue) : adaptNeutralBorder(context),
                                width: selected ? 2 : 1,
                              ),
                            ),
                            child: Icon(
                              e.value,
                              color: selected ? adaptOnTint(context, Colors.blue) : adaptNeutralFg(context),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 30),
          const Text('Резервное копирование', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListTile(
              leading: const Icon(Icons.backup, color: Colors.green),
              title: const Text('Сохранить резервную копию', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Скопируйте код или отправьте на почту'),
              onTap: _backupAll,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListTile(
              leading: const Icon(Icons.restore, color: Colors.orange),
              title: const Text('Восстановить из копии', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Вставьте код для восстановления'),
              onTap: _restoreAll,
            ),
          ),

          const SizedBox(height: 30),
          const Row(children: [
            Text('Мои расценки (CSV)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(width: 6),
            Icon(Icons.workspace_premium, size: 18, color: Colors.orange),
          ]),
          const SizedBox(height: 10),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListTile(
              leading: const Icon(Icons.upload_file, color: Colors.blue),
              title: const Text('Экспорт прайса в CSV', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Цены материалов, наценка и справочник работ'),
              onTap: _exportPricesCsv,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListTile(
              leading: const Icon(Icons.download_for_offline, color: Colors.teal),
              title: const Text('Импорт прайса из CSV', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Загрузите цены из вставленного CSV-текста'),
              onTap: _importPricesCsv,
            ),
          ),

          const SizedBox(height: 30),
          const Text('Поддержка', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Обратная связь не относится к резервному копированию — это связь с разработчиком.',
              style: TextStyle(fontSize: 12, color: secondary)),
          const SizedBox(height: 10),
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
          Text('Версия 1.0.0 (Бета).\nВ период тестирования все функции доступны бесплатно.',
              style: TextStyle(color: secondary, fontSize: 12)),
        ],
      ),
    );
  }
}