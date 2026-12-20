import 'package:flutter/material.dart';

class FoggoSidebarDestination {
  const FoggoSidebarDestination({
    required this.id,
    required this.label,
    required this.icon,
    this.selectedIcon,
    this.badgeCount,
    this.enabled = true,
  });

  final String id;
  final String label;
  final IconData icon;
  final IconData? selectedIcon;
  final int? badgeCount;
  final bool enabled;
}

class FoggoSidebar extends StatelessWidget {
  const FoggoSidebar({
    super.key,
    this.brandTitle = 'FOGGO',
    this.brandSubtitle = 'Cloud Drive',
    required this.destinations,
    required this.selectedDestinationId,
    required this.onSelectDestination,
    this.onPrimaryAction,
    this.primaryActionLabel = 'New',
    this.primaryActionIcon = Icons.add,
    this.primaryActionTooltip,
    this.storageUsedFraction,
    this.storageSummaryText,
    this.statusNotice,
    this.compact = false,
    this.width = 264,
  });

  final String brandTitle;
  final String? brandSubtitle;
  final List<FoggoSidebarDestination> destinations;
  final String selectedDestinationId;
  final ValueChanged<String> onSelectDestination;
  final VoidCallback? onPrimaryAction;
  final String primaryActionLabel;
  final IconData primaryActionIcon;
  final String? primaryActionTooltip;
  final double? storageUsedFraction;
  final String? storageSummaryText;
  final String? statusNotice;
  final bool compact;
  final double width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      container: true,
      label: '$brandTitle navigation sidebar',
      child: Material(
        color: colorScheme.surfaceContainerLow,
        child: SizedBox(
          width: compact ? 80 : width,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(color: colorScheme.outlineVariant),
              ),
            ),
            child: SafeArea(
              child: Column(
                crossAxisAlignment:
                    compact ? CrossAxisAlignment.center : CrossAxisAlignment.stretch,
                children: [
                  _SidebarHeader(
                    brandTitle: brandTitle,
                    brandSubtitle: brandSubtitle,
                    compact: compact,
                  ),
                  if (onPrimaryAction != null || primaryActionTooltip != null)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 12 : 16,
                        vertical: 8,
                      ),
                      child: _PrimaryActionButton(
                        label: primaryActionLabel,
                        icon: primaryActionIcon,
                        tooltip: primaryActionTooltip,
                        compact: compact,
                        onPressed: onPrimaryAction,
                      ),
                    ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.separated(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 10 : 12,
                        vertical: 4,
                      ),
                      itemCount: destinations.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 4),
                      itemBuilder: (context, index) {
                        final item = destinations[index];
                        final isSelected = item.id == selectedDestinationId;
                        return _SidebarNavItem(
                          destination: item,
                          isSelected: isSelected,
                          compact: compact,
                          onTap: item.enabled
                              ? () => onSelectDestination(item.id)
                              : null,
                        );
                      },
                    ),
                  ),
                  if (!compact &&
                      (storageUsedFraction != null ||
                          storageSummaryText != null ||
                          statusNotice != null))
                    _SidebarFooter(
                      storageUsedFraction: storageUsedFraction,
                      storageSummaryText: storageSummaryText,
                      statusNotice: statusNotice,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarHeader extends StatelessWidget {
  const _SidebarHeader({
    required this.brandTitle,
    required this.brandSubtitle,
    required this.compact,
  });

  final String brandTitle;
  final String? brandSubtitle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        compact ? 12 : 20,
        20,
        compact ? 12 : 20,
        12,
      ),
      child: Row(
        mainAxisAlignment:
            compact ? MainAxisAlignment.center : MainAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.cloud_outlined,
              size: 20,
              color: colorScheme.onSecondaryContainer,
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    brandTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  if (brandSubtitle != null && brandSubtitle!.isNotEmpty)
                    Text(
                      brandSubtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PrimaryActionButton extends StatelessWidget {
  const _PrimaryActionButton({
    required this.label,
    required this.icon,
    required this.tooltip,
    required this.compact,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final String? tooltip;
  final bool compact;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final Widget button = compact
        ? IconButton.filledTonal(
            onPressed: onPressed,
            icon: Icon(icon),
            tooltip: tooltip ?? label,
          )
        : FilledButton.tonalIcon(
            onPressed: onPressed,
            icon: Icon(icon),
            label: Text(label),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );

    if (tooltip != null && !compact) {
      return Tooltip(
        message: tooltip!,
        child: button,
      );
    }
    return button;
  }
}

class _SidebarNavItem extends StatelessWidget {
  const _SidebarNavItem({
    required this.destination,
    required this.isSelected,
    required this.compact,
    required this.onTap,
  });

  final FoggoSidebarDestination destination;
  final bool isSelected;
  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final Color backgroundColor = isSelected
        ? colorScheme.secondaryContainer
        : Colors.transparent;
    final Color foregroundColor = !destination.enabled
        ? colorScheme.onSurfaceVariant
        : isSelected
            ? colorScheme.onSecondaryContainer
            : colorScheme.onSurface;
    final IconData iconData =
        isSelected ? (destination.selectedIcon ?? destination.icon) : destination.icon;

    final Widget tile = Semantics(
      button: true,
      selected: isSelected,
      enabled: destination.enabled,
      label: destination.label,
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 0 : 14,
              vertical: 10,
            ),
            child: compact
                ? Center(
                    child: Icon(
                      iconData,
                      size: 22,
                      color: foregroundColor,
                    ),
                  )
                : Row(
                    children: [
                      Icon(
                        iconData,
                        size: 20,
                        color: foregroundColor,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          destination.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: foregroundColor,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                      ),
                      if (destination.badgeCount != null &&
                          destination.badgeCount! > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            destination.badgeCount! > 99
                                ? '99+'
                                : '${destination.badgeCount}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );

    if (compact) {
      return Tooltip(
        message: destination.label,
        child: tile,
      );
    }
    return tile;
  }
}

class _SidebarFooter extends StatelessWidget {
  const _SidebarFooter({
    required this.storageUsedFraction,
    required this.storageSummaryText,
    required this.statusNotice,
  });

  final double? storageUsedFraction;
  final String? storageSummaryText;
  final String? statusNotice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final double? clampedFraction = storageUsedFraction == null
        ? null
        : storageUsedFraction!.clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (clampedFraction != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: clampedFraction,
                minHeight: 6,
                backgroundColor: colorScheme.surfaceContainerHighest,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
          ],
          if (storageSummaryText != null && storageSummaryText!.isNotEmpty)
            Text(
              storageSummaryText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          if (statusNotice != null && statusNotice!.isNotEmpty) ...[
            if (storageSummaryText != null && storageSummaryText!.isNotEmpty)
              const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                statusNotice!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}