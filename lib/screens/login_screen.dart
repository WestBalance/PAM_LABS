import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Отдельные формы: ошибки регистрации не должны мешать обычному входу.
  final _loginKey = GlobalKey<FormState>();
  final _registerKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _registerEmailCtrl = TextEditingController();
  final _registerPasswordCtrl = TextEditingController();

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

  String? _passwordValidator(String? value) {
    if (value == null || value.trim().length < 6) {
      return 'Пароль должен содержать минимум 6 символов';
    }
    return null;
  }

  void _submit({required bool registration}) {
    final key = registration ? _registerKey : _loginKey;
    if (!key.currentState!.validate()) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(registration
          ? 'Регистрация проверена локально. Демонстрационный вход.'
          : 'Данные проверены. Демонстрационный вход.'),
    ));
    // go заменяет стек: кнопка «назад» не возвращает к форме входа.
    context.go('/wardrobe');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('StyleMatch')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(Icons.checkroom, size: 72,
            color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 16),
        Text('Ваш гардероб. Ваш стиль.',
            style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        const Text('Собирайте любимые вещи и находите вдохновение для образов.'),
        const SizedBox(height: 24),
        Form(
          key: _loginKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Вход', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailCtrl,
                decoration: const InputDecoration(
                  labelText: 'E-mail', border: OutlineInputBorder()),
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
                validator: _emailValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(registration: false),
                decoration: const InputDecoration(
                  labelText: 'Пароль', border: OutlineInputBorder()),
                validator: _passwordValidator,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => _submit(registration: false),
                child: const Text('Войти'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 16),
        Form(
          key: _registerKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Регистрация', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameCtrl,
                keyboardType: TextInputType.name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                inputFormatters: [LengthLimitingTextInputFormatter(60)],
                decoration: const InputDecoration(
                  labelText: 'Имя', border: OutlineInputBorder()),
                validator: (value) => (value?.trim().length ?? 0) < 2
                    ? 'Введите имя: минимум 2 символа' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _registerEmailCtrl,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'\s'))],
                decoration: const InputDecoration(
                  labelText: 'E-mail', border: OutlineInputBorder()),
                validator: _emailValidator,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _registerPasswordCtrl,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(registration: true),
                decoration: const InputDecoration(
                  labelText: 'Пароль', border: OutlineInputBorder()),
                validator: _passwordValidator,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => _submit(registration: true),
                child: const Text('Зарегистрироваться'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
