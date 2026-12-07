import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../data/mock_style_repository.dart';
import '../models/profile_model.dart';
import '../models/wardrobe_model.dart';
import '../models/outfits_model.dart';
import '../widgets/detail_row.dart';
import '../widgets/outfit_card.dart';
import '../widgets/data_view.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _simulateError = false;
  @override
  void initState() {
    super.initState();
    _simulateError = context.read<MockNetwork>().simulateError;
  }

  void _reload() {
    context.read<ProfileModel>().load();
    context.read<WardrobeModel>().load();
    context.read<OutfitsModel>().load();
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Выйти из аккаунта?'),
        content: const Text('Вы вернётесь на экран входа.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Нет')),
          FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Да, выйти')),
        ],
      ),
    );
    if (confirmed == true && mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ProfileModel>();
    final wardrobe = context.watch<WardrobeModel>();
    final outfits = context.watch<OutfitsModel>();
    final profile = model.profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Профиль'), actions: [
        IconButton(tooltip: 'Обновить данные', onPressed: _reload, icon: const Icon(Icons.refresh)),
      ]),
      body: Column(children: [
        // Единственное исключение: UI знает о mock только ради демонстрации сбоя.
        // Переключатель доступен даже тогда, когда данные профиля не загрузились.
        SwitchListTile(
          title: const Text('Симулировать сбой сети'),
          subtitle: const Text('После переключения нажмите «Обновить» или отправьте форму'),
          value: _simulateError,
          onChanged: (value) {
            setState(() => _simulateError = value);
            context.read<MockNetwork>().simulateError = value;
          },
        ),
        Expanded(child: DataView(
          isLoading: model.isLoading || wardrobe.isLoading || outfits.isLoading,
          error: model.error ?? wardrobe.error ?? outfits.error,
          onRetry: _reload,
          builder: (_) => profile == null
            ? const Center(child: Text('Профиль не найден'))
            : ListView.separated(
                padding: const EdgeInsets.all(16), itemCount: outfits.count + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    final scheme = Theme.of(context).colorScheme;
                    final initials = profile.name.split(' ')
                        .where((part) => part.isNotEmpty).take(2).map((part) => part[0]).join();
                    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Center(child: CircleAvatar(radius: 32,
                        backgroundColor: scheme.primaryContainer,
                        foregroundColor: scheme.onPrimaryContainer, child: Text(initials))),
                      const SizedBox(height: 12),
                      Text(profile.name, textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall),
                      Card(child: Column(children: [
                        DetailRow(label: 'E-mail', value: profile.email),
                        DetailRow(label: 'Город', value: profile.city),
                        DetailRow(label: 'Любимый стиль', value: profile.style),
                        DetailRow(label: 'Вещей в гардеробе', value: '${wardrobe.count}'),
                        DetailRow(label: 'Сохранённых образов', value: '${outfits.count}'),
                      ])),
                      OutlinedButton(onPressed: _logout, child: const Text('Выйти')),
                      const SizedBox(height: 16),
                      Text('Мои образы', style: Theme.of(context).textTheme.titleLarge),
                    ]);
                  }
                  final outfit = outfits.items[index - 1];
                  return OutfitCard(key: ValueKey(outfit.id), outfit: outfit,
                    onTap: () => context.push('/outfits/${outfit.id}'));
                },
              ),
        )),
      ]),
    );
  }
}
