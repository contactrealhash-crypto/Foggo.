import 'package:flutter/material.dart';

enum FoggoViewMode { list, grid }

class FoggoToolbarAction {
  const FoggoToolbarAction({
    required this.id,
    required this.label,
    required this.icon,
    this.onPressed,
    this.tooltip,
  });

  final String id;
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
}

class FoggoToolbar extends StatelessWidget {
  const FoggoToolbar({
    super.key,
    required this.title,
    this.subtitle,
    this.searchController,
    this.searchQuery,
    this.onSearchChanged,
    this.onSearchSubmitted,
    this.onClearSearch,
    this.searchHintText = 'Search files and folders',
    this.viewMode = FoggoViewMode.list,
    this.onViewModeChanged,
    this.actions = const [],
    this.onOpenMenu,
    this.isLoading = false,
  });

  final String title;
  final String? subtitle;
  final TextEditingController? searchController;
  final String? searchQuery;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<String>? onSearchSubmitted;
  final VoidCallback? onClearSearch;
  final String searchHintText;
  final FoggoViewMode viewMode;
  final ValueChanged<FoggoViewMode>? onViewModeChanged;
  final List<FoggoToolbarAction> actions;
  final VoidCallback? onOpenMenu;
  final bool isLoading;

  bool get _hasSearchText {
    if (searchController != null) {
      return searchController!.text.isNotEmpty;
    }
    return (searchQuery ?? '').isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: colorScheme.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: colorScheme.outlineVariant),
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isCompact = constraints.maxWidth < 760;

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isCompact ? 12 : 20,
                    vertical: 12,
                  ),
                  child: isCompact
                      ? _buildCompactLayout(context)
                      : _buildWideLayout(context),
                ),
                if (isLoading)
                  LinearProgressIndicator(
                    minHeight: 2,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildWideLayout(BuildContext context) {
    return Row(
      children: [
        if (onOpenMenu != null) ...[
          IconButton(
            onPressed: onOpenMenu,
            icon: const Icon(Icons.menu),
            tooltip: 'Open navigation menu',
          ),
          const SizedBox(width: 8),
        ],
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 240),
          child: _ToolbarTitle(title: title, subtitle: subtitle),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: _buildSearchField(context),
            ),
          ),
        ),
        const SizedBox(width: 16),
        if (onViewModeChanged != null) ...[
          _ViewModeToggle(
            viewMode: viewMode,
            onChanged: onViewModeChanged!,
          ),
          const SizedBox(width: 8),
        ],
        ...actions.map(
          (action) => Padding(
            padding: const EdgeInsets.only(left: 4),
            child: IconButton(
              onPressed: action.onPressed,
              icon: Icon(action.icon),
              tooltip: action.tooltip ?? action.label,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompactLayout(BuildContext context) {
    final bool collapseActions = actions.length > 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (onOpenMenu != null) ...[
              IconButton(
                onPressed: onOpenMenu,
                icon: const Icon(Icons.menu),
                tooltip: 'Open navigation menu',
              ),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: _ToolbarTitle(title: title, subtitle: subtitle),
            ),
            if (onViewModeChanged != null) ...[
              const SizedBox(width: 8),
              _ViewModeToggle(
                viewMode: viewMode,
                onChanged: onViewModeChanged!,
              ),
            ],
            if (!collapseActions)
              ...actions.map(
                (action) => IconButton(
                  onPressed: action.onPressed,
                  icon: Icon(action.icon),
                  tooltip: action.tooltip ?? action.label,
                ),
              )
            else
              PopupMenuButton<String>(
                tooltip: 'More actions',
                onSelected: (id) {
                  for (final action in actions) {
                    if (action.id == id && action.onPressed != null) {
                      action.onPressed!();
                      break;
                    }
                  }
                },
                itemBuilder: (context) => actions
                    .map(
                      (action) => PopupMenuItem<String>(
                        value: action.id,
                        enabled: action.onPressed != null,
                        child: Row(
                          children: [
                            Icon(action.icon, size: 18),
                            const SizedBox(width: 10),
                            Text(action.label),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
          ],
        ),
        const SizedBox(height: 10),
        _buildSearchField(context),
      ],
    );
  }

  Widget _buildSearchField(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      textField: true,
      label: searchHintText,
      child: TextField(
        controller: searchController,
        onChanged: onSearchChanged,
        onSubmitted: onSearchSubmitted,
        textInputAction: TextInputAction.search,
        style: theme.textTheme.bodyMedium,
        decoration: InputDecoration(
          hintText: searchHintText,
          hintStyle: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
          prefixIcon: Icon(
            Icons.search,
            size: 20,
            color: colorScheme.onSurfaceVariant,
          ),
          suffixIcon: _hasSearchText
              ? IconButton(
                  onPressed: () {
                    searchController?.clear();
                    onClearSearch?.call();
                    onSearchChanged?.call('');
                  },
                  icon: const Icon(Icons.close, size: 18),
                  tooltip: 'Clear search',
                )
              : null,
          filled: true,
          fillColor: colorScheme.surfaceContainerHigh,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
          ),
        ),
      ),
    );
  }
}

class _ToolbarTitle extends StatelessWidget {
  const _ToolbarTitle({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurface,
          ),
        ),
        if (subtitle != null && subtitle!.isNotEmpty)
          Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

class _ViewModeToggle extends StatelessWidget {
  const _ViewModeToggle({
    required this.viewMode,
    required this.onChanged,
  });

  final FoggoViewMode viewMode;
  final ValueChanged<FoggoViewMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<FoggoViewMode>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment<FoggoViewMode>(
          value: FoggoViewMode.list,
          icon: Icon(Icons.view_list_outlined, size: 18),
          tooltip: 'List view',
        ),
        ButtonSegment<FoggoViewMode>(
          value: FoggoViewMode.grid,
          icon: Icon(Icons.grid_view_outlined, size: 18),
          tooltip: 'Grid view',
        ),
      ],
      selected: {viewMode},
      onSelectionChanged: (selection) {
        if (selection.isNotEmpty) {
          onChanged(selection.first);
        }
      },
    );
  }
}