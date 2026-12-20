import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/image_storage.dart';
import '../theme.dart';

/// 保存してある画像を小さな正方形で見せる。
class RecordThumbnail extends StatefulWidget {
  const RecordThumbnail({
    super.key,
    required this.images,
    required this.imageId,
    this.size = 52,
  });

  final ImageStorage images;
  final String imageId;
  final double size;

  @override
  State<RecordThumbnail> createState() => _RecordThumbnailState();
}

class _RecordThumbnailState extends State<RecordThumbnail> {
  late Future<Uint8List?> _bytes = widget.images.read(widget.imageId);

  @override
  void didUpdateWidget(RecordThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageId != widget.imageId) {
      _bytes = widget.images.read(widget.imageId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: widget.size,
        height: widget.size,
        color: AppColors.line,
        child: FutureBuilder(
          future: _bytes,
          builder: (context, snapshot) {
            final bytes = snapshot.data;
            if (bytes != null) {
              return Image.memory(
                bytes,
                fit: BoxFit.cover,
                semanticLabel: '記録の画像',
                errorBuilder: (_, _, _) => const _BrokenImage(),
              );
            }
            return snapshot.connectionState == ConnectionState.done
                ? const _BrokenImage()
                : const SizedBox();
          },
        ),
      ),
    );
  }
}

class _BrokenImage extends StatelessWidget {
  const _BrokenImage();

  @override
  Widget build(BuildContext context) => const Center(
    child: Icon(Icons.broken_image_outlined, color: AppColors.mutedText),
  );
}

/// 入力画面の画像欄。まだなければ追加のボタン、あれば画像を見せる。
class ImageField extends StatelessWidget {
  const ImageField({
    super.key,
    required this.bytes,
    required this.onPick,
    required this.onRemove,
  });

  final Uint8List? bytes;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final bytes = this.bytes;
    if (bytes == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: onPick,
          icon: const Icon(Icons.add_photo_alternate_outlined, size: 20),
          label: const Text('画像を追加'),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => _showLarge(context, bytes),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(
              bytes,
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              semanticLabel: '記録の画像（タップで拡大）',
              errorBuilder: (_, _, _) => Container(
                height: 200,
                color: AppColors.line,
                child: const _BrokenImage(),
              ),
            ),
          ),
        ),
        Row(
          children: [
            TextButton(onPressed: onPick, child: const Text('別の画像にする')),
            TextButton(onPressed: onRemove, child: const Text('外す')),
          ],
        ),
      ],
    );
  }

  void _showLarge(BuildContext context, Uint8List bytes) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
          ),
          body: InteractiveViewer(
            maxScale: 5,
            child: Center(child: Image.memory(bytes)),
          ),
        ),
      ),
    );
  }
}
