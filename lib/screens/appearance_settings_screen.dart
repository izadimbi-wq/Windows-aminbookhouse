import 'package:flutter/material.dart';
import '../appearance/appearance_controller.dart';

class AppearanceSettingsScreen extends StatelessWidget {
  const AppearanceSettingsScreen({required this.controller, super.key});
  final AppearanceController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Appearance & Reading Settings')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(child: SwitchListTile(
              secondary: Icon(controller.isNight ? Icons.nightlight_round : Icons.wb_sunny_rounded),
              title: Text(controller.isNight ? 'Night mode' : 'Day mode'),
              subtitle: const Text('Switch between light and dark appearance'),
              value: controller.isNight,
              onChanged: (_) => controller.toggleMode(),
            )),
            const SizedBox(height: 18),
            Text('Page color palette', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text('Choose a comfortable background for the app and reading interface.'),
            const SizedBox(height: 12),
            ...AppearanceController.palettes.map((palette) {
              final selected = controller.paletteId == palette.id;
              final color = controller.isNight ? palette.darkBackground : palette.lightBackground;
              final textColor = controller.isNight ? palette.darkText : palette.lightText;
              return Card(
                child: ListTile(
                  leading: Container(width: 42, height: 42, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8), border: Border.all(color: Theme.of(context).dividerColor)), child: Icon(Icons.menu_book_rounded, color: textColor)),
                  title: Text(palette.name),
                  subtitle: Text(controller.isNight ? 'Night palette' : 'Day palette'),
                  trailing: selected ? const Icon(Icons.check_circle, color: Colors.teal) : null,
                  onTap: () => controller.setPalette(palette.id),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
