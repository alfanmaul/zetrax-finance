import 'package:adaptive_platform_ui/adaptive_platform_ui.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/zetrax_tokens.dart';
import '../../core/widgets/zetrax_controls.dart';
import '../../core/widgets/zetrax_glass.dart';

Future<void> showAddTransactionSheet(BuildContext context) {
  return AdaptiveBottomSheet.show<void>(
    context: context,
    detents: const [AdaptiveSheetDetent.large],
    showDragHandle: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => _AddTransactionSheetContent(
      onPick: (route) {
        Navigator.of(sheetCtx).pop();
        context.push(route);
      },
      onClose: () => Navigator.of(sheetCtx).pop(),
    ),
  );
}

class _AddTransactionSheetContent extends StatelessWidget {
  const _AddTransactionSheetContent({
    required this.onPick,
    required this.onClose,
  });

  final ValueChanged<String> onPick;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
      child: ZetraxGlassSurface(
        borderRadius: BorderRadius.circular(ZetraxRadius.sheet),
        padding: const EdgeInsets.all(ZetraxSpace.s24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Tambah transaksi',
                      style: TextStyle(
                        fontSize: 24,
                        height: 32 / 24,
                        fontWeight: FontWeight.w600,
                        color: zc.text,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: onClose,
                    icon: Icon(Icons.close_rounded, color: zc.muted),
                  ),
                ],
              ),
              Text(
                'Mulai dari cara yang paling nyaman.',
                style: TextStyle(fontSize: 13, color: zc.muted),
              ),
              const SizedBox(height: 16),
              _MethodTile(
                icon: Icons.edit_note_rounded,
                title: 'Manual',
                subtitle: 'Isi nominal dan kategori sendiri.',
                onTap: () => onPick('/add-transaction'),
              ),
              const SizedBox(height: 8),
              _MethodTile(
                icon: Icons.mic_none_rounded,
                title: 'Suara',
                subtitle: 'Ucapkan, lalu tinjau transaksimu.',
                onTap: () => onPick('/voice-transaction'),
              ),
              const SizedBox(height: 8),
              _MethodTile(
                icon: Icons.camera_alt_outlined,
                title: 'Pindai struk',
                subtitle: 'Foto bukti, cek detail, lalu simpan.',
                onTap: () => onPick('/receipt-scanner'),
              ),
              const SizedBox(height: 16),
              ZetraxButton(
                label: 'Batal',
                emphasis: ZetraxButtonEmphasis.secondary,
                onPressed: onClose,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final zc = context.zc;
    return Material(
      color: zc.surface,
      borderRadius: BorderRadius.circular(ZetraxRadius.button),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ZetraxRadius.button),
        child: Padding(
          padding: const EdgeInsets.all(ZetraxSpace.s16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: zc.tint,
                  borderRadius: BorderRadius.circular(ZetraxRadius.small),
                ),
                child: Icon(icon, size: 22, color: zc.primaryText),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: zc.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 13, color: zc.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
