import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../domain/repositories/player_photos_repository.dart';
import '../../theme/app_theme_tokens.dart';
import '../../utils/constants.dart';
import 'photo_crop_dialog.dart';
import 'player_image.dart';

void showIconPickerModal({
  required BuildContext context,
  required List<String> takenIcons,
  required void Function(String) onSelected,
  String? currentIcon,
  String? groupId,
  bool isAdmin = false,
  Future<Uint8List?> Function()? pickImageOverride,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => _IconPickerSheet(
      takenIcons: takenIcons,
      onSelected: onSelected,
      currentIcon: currentIcon,
      groupId: groupId,
      isAdmin: isAdmin,
      pickImageOverride: pickImageOverride,
    ),
  );
}

class _IconPickerSheet extends StatefulWidget {
  const _IconPickerSheet({
    required this.takenIcons,
    required this.onSelected,
    this.currentIcon,
    this.groupId,
    required this.isAdmin,
    this.pickImageOverride,
  });

  final List<String> takenIcons;
  final void Function(String) onSelected;
  final String? currentIcon;
  final String? groupId;
  final bool isAdmin;
  final Future<Uint8List?> Function()? pickImageOverride;

  @override
  State<_IconPickerSheet> createState() => _IconPickerSheetState();
}

class _IconPickerSheetState extends State<_IconPickerSheet> {
  bool _checkingPhotos = true;
  bool _photosAvailable = false;
  bool _isCloud = false;
  bool _uploading = false;
  String? _galleryError;
  List<PlayerPhotoItem> _cloudPhotos = const [];
  bool _loadingCloud = false;

  PlayerPhotosRepository? get _repo =>
      AppServices.isInitialized ? AppServices.instance.playerPhotos : null;

  @override
  void initState() {
    super.initState();
    _initPhotos();
  }

  Future<void> _initPhotos() async {
    final repo = _repo;
    final gid = widget.groupId;
    if (repo == null || gid == null || gid.isEmpty) {
      if (mounted) setState(() => _checkingPhotos = false);
      return;
    }
    if (repo.isCloud && !widget.isAdmin) {
      if (mounted) setState(() => _checkingPhotos = false);
      return;
    }
    final available = await repo.isAvailable(gid);
    if (!mounted) return;
    setState(() {
      _photosAvailable = available;
      _isCloud = repo.isCloud;
      _checkingPhotos = false;
    });
    if (available && repo.isCloud) {
      _loadCloudPhotos();
    }
  }

  Future<void> _loadCloudPhotos() async {
    final repo = _repo;
    final gid = widget.groupId;
    if (repo == null || gid == null) return;
    setState(() => _loadingCloud = true);
    try {
      final list = await repo.listPhotos(gid);
      if (!mounted) return;
      setState(() {
        _cloudPhotos = list;
        _loadingCloud = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingCloud = false);
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    final repo = _repo;
    final gid = widget.groupId;
    if (repo == null || gid == null) return;

    setState(() => _galleryError = null);
    try {
      Uint8List? rawBytes;
      if (widget.pickImageOverride != null) {
        rawBytes = await widget.pickImageOverride!();
      } else {
        final result = await FilePicker.pickFiles(
          type: FileType.image,
          withData: true,
        );
        if (result == null || result.files.isEmpty) return;
        final file = result.files.first;
        rawBytes = file.bytes;
        if (rawBytes == null && !kIsWeb && file.path != null) {
          rawBytes = await File(file.path!).readAsBytes();
        }
      }
      if (rawBytes == null || rawBytes.isEmpty || !mounted) return;

      final cropped = await PhotoCropDialog.show(context, rawBytes);
      if (cropped == null || !mounted) return;

      setState(() => _uploading = true);
      final iconValue = await repo.uploadPhoto(
        groupId: gid,
        pngBytes: cropped,
      );
      if (!mounted) return;
      widget.onSelected(iconValue);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _galleryError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _deleteCloudPhoto(PlayerPhotoItem item) async {
    final repo = _repo;
    final gid = widget.groupId;
    if (repo == null || gid == null) return;

    final inUse = widget.takenIcons.contains(item.url) ||
        widget.currentIcon == item.url;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Apagar foto da nuvem?'),
        content: Text(
          inUse
              ? 'Algum jogador está usando esta foto. Ao apagar, ele voltará a mostrar o ícone padrão. Continuar?'
              : 'Esta foto será apagada da nuvem do grupo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Apagar'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    try {
      await repo.deletePhoto(groupId: gid, photoIdOrPath: item.path);
      await _loadCloudPhotos();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao apagar foto: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final showGallery = _photosAvailable;
    final showCloud = _photosAvailable && _isCloud;
    final tabCount = 1 + (showGallery ? 1 : 0) + (showCloud ? 1 : 0);

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.cardRadius),
        ),
        border: Border(
          top: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: DefaultTabController(
        length: tabCount,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: tokens.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Escolher Ícone',
              style: TextStyle(
                fontFamily: tokens.bodyFontFamily,
                color: tokens.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
            if (!_checkingPhotos && tabCount > 1) ...[
              const SizedBox(height: 8),
              TabBar(
                tabs: [
                  const Tab(text: 'Ícones'),
                  if (showGallery) const Tab(text: 'Galeria'),
                  if (showCloud) const Tab(text: 'Cloud'),
                ],
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              height: 380,
              child: tabCount == 1
                  ? _buildIconsTab(tokens)
                  : TabBarView(
                      children: [
                        _buildIconsTab(tokens),
                        if (showGallery) _buildGalleryTab(tokens),
                        if (showCloud) _buildCloudTab(tokens),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconsTab(AppThemeTokens tokens) {
    // Ícones "já usados" valem apenas para ícones embutidos do app.
    final builtInTaken =
        widget.takenIcons.where(PlayerImage.isBuiltInAsset).toSet();
    final sortedIcons = List<String>.from(availablePlayerIcons)
      ..sort((a, b) {
        final aTaken = builtInTaken.contains(a) && a != widget.currentIcon;
        final bTaken = builtInTaken.contains(b) && b != widget.currentIcon;
        if (aTaken == bTaken) return a.compareTo(b);
        return aTaken ? 1 : -1;
      });

    return ListView.builder(
      padding: EdgeInsets.zero,
      itemCount: (sortedIcons.length / 4).ceil(),
      itemBuilder: (ctx, rowIndex) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: List.generate(4, (colIndex) {
              final iconIndex = rowIndex * 4 + colIndex;
              if (iconIndex >= sortedIcons.length) {
                return const Expanded(child: SizedBox());
              }
              final path = sortedIcons[iconIndex];
              final bool selected = widget.currentIcon == path;
              final bool isTaken =
                  builtInTaken.contains(path) && path != widget.currentIcon;

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: colIndex < 3 ? 12 : 0),
                  child: GestureDetector(
                    onTap: isTaken
                        ? null
                        : () {
                            widget.onSelected(path);
                            Navigator.pop(ctx);
                          },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? tokens.accentSoft
                            : (isTaken
                                ? tokens.surfaceAlt.withValues(alpha: 0.5)
                                : tokens.surfaceAlt),
                        border: Border.all(
                          color: selected
                              ? tokens.accent
                              : (isTaken ? Colors.transparent : tokens.border),
                          width: selected ? 2 : 1,
                        ),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: Opacity(
                        opacity: isTaken ? 0.2 : 1.0,
                        child: PlayerImage(
                          icon: path,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        );
      },
    );
  }

  Widget _buildGalleryTab(AppThemeTokens tokens) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.photo_library_outlined, size: 48, color: tokens.accentText),
            const SizedBox(height: 12),
            Text(
              'Fica melhor com PNG de fundo transparente: aparece a cor da carta.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: tokens.textMuted),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: _uploading ? null : _pickAndUploadPhoto,
                icon: _uploading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file),
                label: Text(_uploading ? 'Enviando...' : 'Escolher da galeria'),
              ),
            ),
            if (_galleryError != null) ...[
              const SizedBox(height: 12),
              Text(
                _galleryError!,
                textAlign: TextAlign.center,
                style: TextStyle(color: tokens.error, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCloudTab(AppThemeTokens tokens) {
    if (_loadingCloud) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_cloudPhotos.isEmpty) {
      return Center(
        child: Text(
          'Nenhuma foto enviada para o grupo ainda.',
          style: TextStyle(color: tokens.textMuted),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${_cloudPhotos.length}/${PlayerPhotosRepository.maxCloudPhotosPerGroup} fotos no grupo',
          style: TextStyle(fontSize: 12, color: tokens.textMuted),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: _cloudPhotos.length,
            itemBuilder: (ctx, i) {
              final item = _cloudPhotos[i];
              return Stack(
                children: [
                  Positioned.fill(
                    child: InkWell(
                      onTap: () {
                        widget.onSelected(item.url);
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: tokens.surfaceAlt,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: widget.currentIcon == item.url
                                ? tokens.accent
                                : tokens.border,
                            width: widget.currentIcon == item.url ? 2 : 1,
                          ),
                        ),
                        padding: const EdgeInsets.all(6),
                        child: PlayerImage(icon: item.url, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 2,
                    right: 2,
                    child: IconButton(
                      tooltip: 'Apagar foto',
                      icon: Icon(Icons.delete_outline,
                          size: 18, color: tokens.error),
                      onPressed: () => _deleteCloudPhoto(item),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
