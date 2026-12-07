import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _loginKey = GlobalKey<FormState>();
  final _registerKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _registerEmailCtrl = TextEditingController();
  final _registerPasswordCtrl = TextEditingController();
  bool _registration = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    _registerEmailCtrl.dispose();
    _registerPasswordCtrl.dispose();
    super.dispose();
  }

  String? _emailValidator(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Введите e-mail';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Введите e-mail вида name@example.com';
    }
    return null;
  }

  String? _passwordValidator(String? value) =>
    value == null || value.trim().length < 6
      ? 'Пароль должен содержать минимум 6 символов' : null;

  void _submit() {
    final key = _registration ? _registerKey : _loginKey;
    if (!key.currentState!.validate()) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Данные проверены. Вход выполнен локально.')),
    );
    context.go('/wardrobe');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('StyleMatch')),
    body: SafeArea(
      // SafeArea учитывает системные панели; прокрутка помогает при клавиатуре.
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Center(child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Icon(Icons.checkroom, size: 48, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text('Ваш гардероб. Ваш стиль.', textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 20),
            // Регистрация теперь доступна вверху, а не после длинной формы входа.
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Вход')),
                ButtonSegment(value: true, label: Text('Регистрация')),
              ],
              selected: {_registration},
              onSelectionChanged: (value) => setState(() => _registration = value.single),
            ),
            const SizedBox(height: 24),
            Form(
              key: _registration ? _registerKey : _loginKey,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (_registration) ...[
                  TextFormField(
                    controller: _nameCtrl, keyboardType: TextInputType.name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [LengthLimitingTextInputFormatter(60)],
                    decoration: const InputDecoration(labelText: 'Имя', border: OutlineInputBorder()),
                    validator: (value) => (value?.trim().length ?? 0) < 2
                      ? 'Введите имя: минимум 2 символа' : null,
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _registration ? _registerEmailCtrl : _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next, autocorrect: false,
                  inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
                  decoration: const InputDecoration(labelText: 'E-mail', border: OutlineInputBorder()),
                  validator: _emailValidator,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _registration ? _registerPasswordCtrl : _passwordCtrl,
                  obscureText: true, autocorrect: false, enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(labelText: 'Пароль', border: OutlineInputBorder()),
                  validator: _passwordValidator,
                ),
                const SizedBox(height: 24),
                FilledButton(onPressed: _submit,
                  child: Text(_registration ? 'Зарегистрироваться' : 'Войти')),
              ]),
            ),
          ]),
        )),
      ),
    ),
  );
}
