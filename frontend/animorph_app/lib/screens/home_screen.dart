import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

// Ajusta estos imports:
import 'package:animorph_app/providers/auth_provider.dart';
import 'package:animorph_app/providers/image_provider.dart'; // <- nombre correcto

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final ImagePicker _picker = ImagePicker();

  final List<String> _styles = ['shonen', 'seinen', 'kawaii', 'cyberpunk', 'classic'];
  String _selectedStyle = 'shonen';

  Future<void> _pickImage(ImageSource source) async {
    final XFile? image = await _picker.pickImage(source: source);
    if (image != null) _showStyleDialog(File(image.path));
  }

  void _showStyleDialog(File imageFile) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Selecciona un estilo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: _styles.map((style) {
            return RadioListTile<String>(
              title: Text(style.toUpperCase()),
              value: style,
              groupValue: _selectedStyle,
              onChanged: (value) {
                setState(() => _selectedStyle = value!);
                Navigator.pop(context);
                _transformImage(imageFile);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _transformImage(File imageFile) async {
    final auth = context.read<AuthProvider>();
    final images = context.read<AnimeImagesProvider>(); // <- tu provider

    try {
      await images.transformImage(imageFile, _selectedStyle, auth.user!.token);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('¡Imagen transformada con éxito!'), backgroundColor: Colors.green),
      );
      setState(() => _selectedIndex = 1);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screens = [_buildHomeTab(), _buildResultTab(), _buildHistoryTab(), _buildProfileTab()];

    return Scaffold(
      appBar: AppBar(
        title: const Text('AniMorph'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              showAboutDialog(
                context: context,
                applicationName: 'AniMorph',
                applicationVersion: '1.0.0',
                applicationIcon: const Icon(Icons.camera_alt, size: 48),
                children: const [Text('Transforma tus fotos en ilustraciones anime')],
              );
            },
          ),
        ],
      ),
      body: screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.image_outlined), selectedIcon: Icon(Icons.image), label: 'Resultado'),
          NavigationDestination(icon: Icon(Icons.history_outlined), selectedIcon: Icon(Icons.history), label: 'Historial'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Perfil'),
        ],
      ),
    );
  }

  Widget _buildHomeTab() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.camera_alt, size: 120, color: Theme.of(context).colorScheme.primary.withOpacity(0.5)),
            const SizedBox(height: 24),
            Text('Transforma tus fotos en anime', style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 48),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _pickImage(ImageSource.camera),
                icon: const Icon(Icons.camera), label: const Text('Tomar Foto'),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(16)),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _pickImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library), label: const Text('Elegir de Galería'),
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultTab() {
    return Consumer<AnimeImagesProvider>( // <- aquí
      builder: (context, images, child) {
        if (images.currentImage == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.image_not_supported, size: 80, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text('No hay imagen transformada', style: TextStyle(color: Colors.grey[600])),
              ],
            ),
          );
        }

        return SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Image.network(
                        images.currentImage!.transformedUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          height: 300, color: Colors.grey[300],
                          child: const Center(child: Icon(Icons.error, size: 48)),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Estilo: ${images.currentImage!.style.toUpperCase()}',
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 8),
                            Text('Creado: ${_formatDate(images.currentImage!.createdAt)}',
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => Share.share('Mira mi foto transformada con AniMorph!'),
                  icon: const Icon(Icons.share), label: const Text('Compartir'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Imagen guardada')));
                  },
                  icon: const Icon(Icons.download), label: const Text('Descargar'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHistoryTab() {
    return Consumer<AnimeImagesProvider>( // <- aquí
      builder: (context, images, child) {
        if (images.images.isEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final auth = context.read<AuthProvider>();
            images.loadHistory(auth.user!.token);
          });
        }

        if (images.isLoading) return const Center(child: CircularProgressIndicator());

        if (images.images.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.history, size: 80, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text('No hay imágenes en el historial', style: TextStyle(color: Colors.grey[600])),
              ],
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, crossAxisSpacing: 16, mainAxisSpacing: 16, childAspectRatio: 0.75,
          ),
          itemCount: images.images.length,
          itemBuilder: (context, index) {
            final image = images.images[index];
            return Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (_) => Dialog(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.network(image.transformedUrl),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                IconButton(icon: const Icon(Icons.share), onPressed: () => Share.share('Mira mi foto transformada!')),
                                IconButton(
                                  icon: const Icon(Icons.delete),
                                  onPressed: () async {
                                    final auth = context.read<AuthProvider>();
                                    await images.deleteImage(image.id, auth.user!.token);
                                    if (mounted) Navigator.pop(context);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: Image.network(image.transformedUrl, fit: BoxFit.cover)),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(image.style.toUpperCase(),
                          style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildProfileTab() {
    return Consumer<AuthProvider>(
      builder: (context, auth, child) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      child: Text(auth.user!.email[0].toUpperCase(),
                          style: const TextStyle(fontSize: 32, color: Colors.white)),
                    ),
                    const SizedBox(height: 16),
                    Text(auth.user!.email, style: Theme.of(context).textTheme.titleLarge),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const ListTile(leading: Icon(Icons.palette), title: Text('Estilos favoritos'), trailing: Icon(Icons.chevron_right)),
            const ListTile(leading: Icon(Icons.settings), title: Text('Configuración'), trailing: Icon(Icons.chevron_right)),
            const ListTile(leading: Icon(Icons.help), title: Text('Ayuda'), trailing: Icon(Icons.chevron_right)),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Cerrar sesión', style: TextStyle(color: Colors.red)),
              onTap: () async {
                await auth.logout();
                if (!mounted) return;
                Navigator.pushReplacementNamed(context, '/login');
              },
            ),
          ],
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    final m = date.minute.toString().padLeft(2, '0');
    return '${date.day}/${date.month}/${date.year} ${date.hour}:$m';
  }
}
