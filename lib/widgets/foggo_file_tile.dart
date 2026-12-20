import 'package:flutter/material.dart';

enum FoggoFileKind {
  folder,
  document,
  image,
  video,
  audio,
  archive,
  code,
  unknown,
}

enum FoggoFileTileLayout { list, grid }

class FoggoFileAction {
  const FoggoFileAction({
    required this.id,
    required this.label,
    required this.icon,
    this.onSelected,
    this.isDestructive = false,
  });

  final String id;
  final String label;
  final IconData icon;
  final VoidCallback? onSelected;
  final bool isDestructive;
}

class FoggoFileTile extends StatelessWidget {
  const FoggoFileTile({
    super.key,
    required this.name,
    this.kind = FoggoFileKind.unknown,
    this.sizeLabel,
    this.modifiedLabel,
    this.ownerLabel,
    this.statusBadge,
    this.isSelected = false,
    this.isStarred = false,
    this.layout = FoggoFileTileLayout.list,
    this.onTap,
    this.onDoubleTap,
    this.onSelectionChanged,
    this.onToggleStar,
    this.actions = const [],
  });

  final String name;
  final FoggoFileKind kind;
  final String? sizeLabel;
  final String? modifiedLabel;
  final String? ownerLabel;
  final String? statusBadge;
  final bool isSelected;
  final bool isStarred;
  final FoggoFileTileLayout layout;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;
  final ValueChanged<bool>? onSelectionChanged;
  final VoidCallback? onToggleStar;
  final List<FoggoFileAction> actions;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final Color backgroundColor = isSelected
        ? colorScheme.secondaryContainer
        : colorScheme.surface;
    final Color borderColor =
        isSelected ? colorScheme.primary : colorScheme.outlineVariant;

    return Semantics(
      button: onTap != null || onDoubleTap != null,
      selected: isSelected,
      label: _semanticLabel,
      child: Material(
        color: backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: borderColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onDoubleTap: onDoubleTap,
          child: layout == FoggoFileTileLayout.grid
              ? _buildGridContent(context)
              : _buildListContent(context),
        ),
      ),
    );
  }

  String get _semanticLabel {
    final parts = <String>[name, kind.name];
    if (sizeLabel != null && sizeLabel!.isNotEmpty) {
      parts.add(sizeLabel!);
    }
    if (modifiedLabel != null && modifiedLabel!.isNotEmpty) {
      parts.add(modifiedLabel!);
    }
    if (statusBadge != null && statusBadge!.isNotEmpty) {
      parts.add(statusBadge!);
    }
    return parts.join(', ');
  }

  Widget _buildListContent(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final metadataParts = <String>[
      if (ownerLabel != null && ownerLabel!.isNotEmpty) ownerLabel!,
      if (modifiedLabel != null && modifiedLabel!.isNotEmpty) modifiedLabel!,
      if (sizeLabel != null && sizeLabel!.isNotEmpty) sizeLabel!,
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          if (onSelectionChanged != null) ...[
            Checkbox(
              value: isSelected,
              onChanged: (value) => onSelectionChanged!(value ?? false),
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 4),
          ],
          _FileIconBadge(kind: kind, isSelected: isSelected),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: isSelected
                              ? colorScheme.onSecondaryContainer
                              : colorScheme.onSurface,
                        ),
                      ),
                    ),
                    if (statusBadge != null && statusBadge!.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      _StatusChip(label: statusBadge!),
                    ],
                  ],
                ),
                if (metadataParts.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    metadataParts.join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onToggleStar != null)
            IconButton(
              onPressed: onToggleStar,
              icon: Icon(
                isStarred ? Icons.star : Icons.star_border,
                size: 20,
                color: isStarred
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
              tooltip: isStarred ? 'Remove star' : 'Add star',
            ),
          if (actions.isNotEmpty) _FileActionsMenu(actions: actions),
        ],
      ),
    );
  }

  Widget _buildGridContent(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final secondaryParts = <String>[
      if (sizeLabel != null && sizeLabel!.isNotEmpty) sizeLabel!,
      if (modifiedLabel != null && modifiedLabel!.isNotEmpty) modifiedLabel!,
    ];

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _FileIconBadge(kind: kind, isSelected: isSelected),
              const Spacer(),
              if (onSelectionChanged != null)
                Checkbox(
                  value: isSelected,
                  onChanged: (value) => onSelectionChanged!(value ?? false),
                  visualDensity: VisualDensity.compact,
                ),
              if (onToggleStar != null)
                IconButton(
                  onPressed: onToggleStar,
                  icon: Icon(
                    isStarred ? Icons.star : Icons.star_border,
                    size: 18,
                    color: isStarred
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                  visualDensity: VisualDensity.compact,
                  tooltip: isStarred ? 'Remove star' : 'Add star',
                ),
              if (actions.isNotEmpty) _FileActionsMenu(actions: actions),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w500,
              color: isSelected
                  ? colorScheme.onSecondaryContainer
                  : colorScheme.onSurface,
            ),
          ),
          const Spacer(),
          if (statusBadge != null && statusBadge!.isNotEmpty) ...[
            const SizedBox(height: 8),
            _StatusChip(label: statusBadge!),
          ],
          if (secondaryParts.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              secondaryParts.join(' • '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FileIconBadge extends StatelessWidget {
  const _FileIconBadge({
    required this.kind,
    required this.isSelected,
  });

  final FoggoFileKind kind;
  final bool isSelected;

  IconData get _iconData {
    switch (kind) {
      case FoggoFileKind.folder:
        return Icons.folder_outlined;
      case FoggoFileKind.document:
        return Icons.description_outlined;
      case FoggoFileKind.image:
        return Icons.image_outlined;
      case FoggoFileKind.video:
        return Icons.videocam_outlined;
      case FoggoFileKind.audio:
        return Icons.audiotrack_outlined;
      case FoggoFileKind.archive:
        return Icons.folder_zip_outlined;
      case FoggoFileKind.code:
        return Icons.code_outlined;
      case FoggoFileKind.unknown:
        return Icons.insert_drive_file_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: isSelected
            ? colorScheme.surface
            : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        _iconData,
        size: 20,
        color: colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.labelSmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _FileActionsMenu extends StatelessWidget {
  const _FileActionsMenu({required this.actions});

  final List<FoggoFileAction> actions;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopupMenuButton<String>(
      tooltip: 'File actions',
      icon: Icon(
        Icons.more_vert,
        size: 20,
        color: colorScheme.onSurfaceVariant,
      ),
      onSelected: (id) {
        for (final action in actions) {
          if (action.id == id && action.onSelected != null) {
            action.onSelected!();
            break;
          }
        }
      },
      itemBuilder: (context) => actions
          .map(
            (action) => PopupMenuItem<String>(
              value: action.id,
              enabled: action.onSelected != null,
              child: Row(
                children: [
                  Icon(
                    action.icon,
                    size: 18,
                    color: action.isDestructive
                        ? colorScheme.error
                        : colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    action.label,
                    style: action.isDestructive
                        ? TextStyle(color: colorScheme.error)
                        : null,
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}