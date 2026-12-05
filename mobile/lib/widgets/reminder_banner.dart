import 'package:flutter/material.dart';

/// Simple status banner showing offline sync state with elderly-friendly language.
class OfflineSyncBanner extends StatelessWidget {
  final int pendingCount;
  final String offlineMessage;
  final String syncedMessage;
  final VoidCallback onSyncTap;

  const OfflineSyncBanner({
    super.key,
    required this.pendingCount,
    required this.offlineMessage,
    required this.syncedMessage,
    required this.onSyncTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasPending = pendingCount > 0;
    return Card(
      color: hasPending ? const Color(0xFFFFF7ED) : const Color(0xFFECFDF5),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(
              hasPending ? Icons.cloud_upload_outlined : Icons.cloud_done_outlined,
              size: 28,
              color: hasPending ? const Color(0xFFB45309) : const Color(0xFF047857),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                hasPending ? '$pendingCount pending sync. $offlineMessage' : syncedMessage,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.black87,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            if (hasPending)
              TextButton(
                onPressed: onSyncTap,
                child: const Text('Sync'),
              ),
          ],
        ),
      ),
    );
  }
}
