import 'package:frontend_flutter/item_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const configuredUrl = String.fromEnvironment('API_BASE_URL');
  final api = ItemApi(
    baseUri: Uri.parse(
      configuredUrl.isNotEmpty ? configuredUrl : defaultApiBaseUrl,
    ),
  );
  runApp(MyApp(api: api));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.api});

  final ItemApi api;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gestor de tareas',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF315C4B)),
        useMaterial3: true,
      ),
      home: ItemsPage(api: api),
    );
  }
}

class ItemsPage extends StatefulWidget {
  const ItemsPage({super.key, required this.api});

  final ItemApi api;

  @override
  State<ItemsPage> createState() => _ItemsPageState();
}

class _ItemsPageState extends State<ItemsPage> {
  final _titleController = TextEditingController();
  List<Item> _items = [];
  int? _editingId;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  @override
  void dispose() {
    _titleController.dispose();
    widget.api.dispose();
    super.dispose();
  }

  Future<void> _loadItems() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await widget.api.getAll();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _errorMessage(error);
      });
    }
  }

  Future<void> _saveItem() async {
    final title = _titleController.text.trim();
    if (title.isEmpty || _saving) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (_editingId == null) {
        await widget.api.create(title);
      } else {
        await widget.api.update(_editingId!, title);
      }
      if (!mounted) return;
      _titleController.clear();
      setState(() => _editingId = null);
      await _loadItems();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _errorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteItem(Item item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar tarea'),
        content: Text('¿Quieres eliminar "${item.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await widget.api.delete(item.id);
      await _loadItems();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = _errorMessage(error));
    }
  }

  void _editItem(Item item) {
    setState(() {
      _editingId = item.id;
      _titleController.text = item.title;
      _error = null;
    });
  }

  void _cancelEditing() {
    setState(() {
      _editingId = null;
      _titleController.clear();
    });
  }

  String _errorMessage(Object error) {
    if (error is ApiException) return error.message;
    return 'No se pudo conectar con el backend. Verifica que esté iniciado.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestor de tareas'),
        actions: [
          IconButton(
            tooltip: 'Actualizar lista',
            onPressed: _loading ? null : _loadItems,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _editingId == null ? 'Nueva tarea' : 'Editar tarea',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _titleController,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _saveItem(),
                          decoration: const InputDecoration(
                            labelText: 'Título',
                            hintText: 'Escribe una tarea',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: _saving ? null : _saveItem,
                              icon: Icon(
                                _editingId == null ? Icons.add : Icons.save,
                              ),
                              label: Text(
                                _saving
                                    ? 'Guardando...'
                                    : _editingId == null
                                    ? 'Agregar'
                                    : 'Guardar cambios',
                              ),
                            ),
                            if (_editingId != null)
                              TextButton(
                                onPressed: _saving ? null : _cancelEditing,
                                child: const Text('Cancelar'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text(
                      'Tareas',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(width: 8),
                    Chip(label: Text('${_items.length}')),
                  ],
                ),
                if (_error != null)
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(_error!),
                    ),
                  ),
                Expanded(child: _buildList()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildList() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_items.isEmpty) {
      return const Center(
        child: Text('Todavía no hay tareas. Agrega una arriba.'),
      );
    }
    return ListView.separated(
      itemCount: _items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 4),
      itemBuilder: (context, index) {
        final item = _items[index];
        return Card(
          child: ListTile(
            leading: CircleAvatar(child: Text('${index + 1}')),
            title: Text(item.title),
            subtitle: Text('Registro #${item.id}'),
            trailing: Wrap(
              spacing: 0,
              children: [
                IconButton(
                  tooltip: 'Editar',
                  onPressed: () => _editItem(item),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Eliminar',
                  onPressed: () => _deleteItem(item),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
