import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

// ignore: unused_import
import '../theme/app_theme.dart';

enum WorkspaceSection {
  files,
  recent,
  shared,
  starred,
  trash,
}

enum WorkspaceViewMode {
  list,
  grid,
}

enum WorkspaceSortField {
  name,
  modified,
  size,
}

enum WorkspaceSortDirection {
  ascending,
  descending,
}

@immutable
class WorkspaceBreadcrumb {
  const WorkspaceBreadcrumb({
    required this.id,
    required this.label,
  });

  final String id;
  final String label;
}

@immutable
class WorkspaceItem {
  const WorkspaceItem({
    required this.id,
    required this.name,
    required this.isFolder,
    this.sizeBytes,
    this.updatedAt,
    this.mimeType,
    this.isStarred = false,
    this.isShared = false,
  });

  final String id;
  final String name;
  final bool isFolder;
  final int? sizeBytes;
  final DateTime? updatedAt;
  final String? mimeType;
  final bool isStarred;
  final bool isShared;
}

@immutable
class WorkspaceUserSummary {
  const WorkspaceUserSummary({
    this.displayName,
    this.email,
    this.isAuthenticated = false,
  });

  final String? displayName;
  final String? email;
  final bool isAuthenticated;
}

class _FocusSearchIntent extends Intent {
  const _FocusSearchIntent();
}

class WorkspaceScreen extends StatefulWidget {
  const WorkspaceScreen({
    super.key,
    this.selectedSection = WorkspaceSection.files,
    this.onSectionSelected,
    this.breadcrumbs = const <WorkspaceBreadcrumb>[],
    this.onBreadcrumbTap,
    this.items = const <WorkspaceItem>[],
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.onRefresh,
    this.onUploadPressed,
    this.onCreateFolderPressed,
    this.onSearchChanged,
    this.initialSearchQuery = '',
    this.onItemTap,
    this.onItemDownload,
    this.onItemDelete,
    this.onSignInPressed,
    this.onSignOutPressed,
    this.user,
    this.storageStatusMessage = 'Storage usage unavailable',
    this.storageStatusDetail =
        'Quota metrics are not yet available from the storage backend.',
    this.emptyStateTitle,
    this.emptyStateSubtitle,
  });

  final WorkspaceSection selectedSection;
  final ValueChanged<WorkspaceSection>? onSectionSelected;
  final List<WorkspaceBreadcrumb> breadcrumbs;
  final ValueChanged<WorkspaceBreadcrumb>? onBreadcrumbTap;
  final List<WorkspaceItem> items;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final VoidCallback? onRefresh;
  final VoidCallback? onUploadPressed;
  final VoidCallback? onCreateFolderPressed;
  final ValueChanged<String>? onSearchChanged;
  final String initialSearchQuery;
  final ValueChanged<WorkspaceItem>? onItemTap;
  final ValueChanged<WorkspaceItem>? onItemDownload;
  final ValueChanged<WorkspaceItem>? onItemDelete;
  final VoidCallback? onSignInPressed;
  final VoidCallback? onSignOutPressed;
  final WorkspaceUserSummary? user;
  final String storageStatusMessage;
  final String storageStatusDetail;
  final String? emptyStateTitle;
  final String? emptyStateSubtitle;

  @override
  State<WorkspaceScreen> createState() => _WorkspaceScreenState();
}

class _WorkspaceScreenState extends State<WorkspaceScreen> {
  static const Color _bgCanvas = Color(0xFF0A101D);
  static const Color _bgSurface = Color(0xFF11192B);
  static const Color _bgSurfaceElevated = Color(0xFF17233A);
  static const Color _borderSubtle = Color(0xFF24344D);
  static const Color _accentCyan = Color(0xFF22D3EE);
  static const Color _accentBlue = Color(0xFF38BDF8);
  static const Color _textPrimary = Color(0xFFF1F5F9);
  static const Color _textSecondary = Color(0xFF94A3B8);
  static const Color _errorRed = Color(0xFFF87171);

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final TextEditingController _searchController;
  final FocusNode _searchFocusNode = FocusNode();

  WorkspaceViewMode _viewMode = WorkspaceViewMode.list;
  WorkspaceSortField _sortField = WorkspaceSortField.name;
  WorkspaceSortDirection _sortDirection = WorkspaceSortDirection.ascending;
  String _localSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _localSearchQuery = widget.initialSearchQuery;
    _searchController = TextEditingController(text: widget.initialSearchQuery);
  }

  @override
  void didUpdateWidget(covariant WorkspaceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSearchQuery != widget.initialSearchQuery &&
        widget.initialSearchQuery != _searchController.text) {
      _searchController.text = widget.initialSearchQuery;
      _localSearchQuery = widget.initialSearchQuery;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _handleSearchChanged(String value) {
    setState(() {
      _localSearchQuery = value;
    });
    widget.onSearchChanged?.call(value);
  }

  void _clearSearch() {
    _searchController.clear();
    _handleSearchChanged('');
  }

  void _toggleSortDirection() {
    setState(() {
      _sortDirection = _sortDirection == WorkspaceSortDirection.ascending
          ? WorkspaceSortDirection.descending
          : WorkspaceSortDirection.ascending;
    });
  }

  List<WorkspaceItem> get _filteredAndSortedItems {
    final query = _localSearchQuery.trim().toLowerCase();
    final filtered = query.isEmpty
        ? List<WorkspaceItem>.from(widget.items)
        : widget.items
            .where((item) => item.name.toLowerCase().contains(query))
            .toList();

    filtered.sort((a, b) {
      if (a.isFolder != b.isFolder) {
        return a.isFolder ? -1 : 1;
      }
      int comparison;
      switch (_sortField) {
        case WorkspaceSortField.name:
          comparison = a.name.toLowerCase().compareTo(b.name.toLowerCase());
          break;
        case WorkspaceSortField.modified:
          final aTime = a.updatedAt?.millisecondsSinceEpoch ?? -1;
          final bTime = b.updatedAt?.millisecondsSinceEpoch ?? -1;
          comparison = aTime.compareTo(bTime);
          break;
        case WorkspaceSortField.size:
          final aSize = a.sizeBytes ?? -1;
          final bSize = b.sizeBytes ?? -1;
          comparison = aSize.compareTo(bSize);
          break;
      }
      return _sortDirection == WorkspaceSortDirection.ascending
          ? comparison
          : -comparison;
    });

    return filtered;
  }

  String _sectionLabel(WorkspaceSection section) {
    switch (section) {
      case WorkspaceSection.files:
        return 'Files';
      case WorkspaceSection.recent:
        return 'Recent';
      case WorkspaceSection.shared:
        return 'Shared';
      case WorkspaceSection.starred:
        return 'Starred';
      case WorkspaceSection.trash:
        return 'Trash';
    }
  }

  IconData _sectionIcon(WorkspaceSection section) {
    switch (section) {
      case WorkspaceSection.files:
        return Icons.folder_outlined;
      case WorkspaceSection.recent:
        return Icons.schedule_outlined;
      case WorkspaceSection.shared:
        return Icons.people_outline;
      case WorkspaceSection.starred:
        return Icons.star_outline;
      case WorkspaceSection.trash:
        return Icons.delete_outline;
    }
  }

  String _sortFieldLabel(WorkspaceSortField field) {
    switch (field) {
      case WorkspaceSortField.name:
        return 'Name';
      case WorkspaceSortField.modified:
        return 'Modified';
      case WorkspaceSortField.size:
        return 'Size';
    }
  }

  IconData _itemIcon(WorkspaceItem item) {
    if (item.isFolder) {
      return Icons.folder_rounded;
    }
    final mime = (item.mimeType ?? '').toLowerCase();
    final name = item.name.toLowerCase();
    if (mime.startsWith('image/') ||
        name.endsWith('.png') ||
        name.endsWith('.jpg') ||
        name.endsWith('.jpeg') ||
        name.endsWith('.webp')) {
      return Icons.image_outlined;
    }
    if (mime.startsWith('video/') || name.endsWith('.mp4')) {
      return Icons.movie_outlined;
    }
    if (mime.startsWith('audio/') || name.endsWith('.mp3')) {
      return Icons.audio_file_outlined;
    }
    if (mime.contains('pdf') || name.endsWith('.pdf')) {
      return Icons.picture_as_pdf_outlined;
    }
    if (mime.contains('zip') ||
        name.endsWith('.zip') ||
        name.endsWith('.tar') ||
        name.endsWith('.gz')) {
      return Icons.archive_outlined;
    }
    return Icons.insert_drive_file_outlined;
  }

  String _formatBytes(int? bytes) {
    if (bytes == null || bytes < 0) {
      return '—';
    }
    if (bytes < 1024) {
      return '$bytes B';
    }
    const units = <String>['KB', 'MB', 'GB', 'TB'];
    double value = bytes / 1024;
    int unitIndex = 0;
    while (value >= 1024 && unitIndex < units.length - 1) {
      value /= 1024;
      unitIndex++;
    }
    return '${value.toStringAsFixed(value >= 10 ? 0 : 1)} ${units[unitIndex]}';
  }

  String _formatDate(DateTime? dateTime) {
    if (dateTime == null) {
      return '—';
    }
    final utc = dateTime.toUtc();
    final year = utc.year.toString().padLeft(4, '0');
    final month = utc.month.toString().padLeft(2, '0');
    final day = utc.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final primaryAccent =
        colorScheme.primary == Colors.blue ? _accentCyan : colorScheme.primary;

    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _FocusSearchIntent(),
        SingleActivator(LogicalKeyboardKey.keyK, meta: true):
            _FocusSearchIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _FocusSearchIntent: CallbackAction<_FocusSearchIntent>(
            onInvoke: (_) {
              _searchFocusNode.requestFocus();
              return null;
            },
          ),
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 960;
            final isMobile = constraints.maxWidth < 600;

            return Scaffold(
              key: _scaffoldKey,
              backgroundColor: _bgCanvas,
              drawer: isDesktop
                  ? null
                  : Drawer(
                      backgroundColor: _bgSurface,
                      surfaceTintColor: Colors.transparent,
                      child: SafeArea(
                        child: _buildSidebar(
                          context,
                          primaryAccent: primaryAccent,
                          closeDrawerOnSelect: true,
                        ),
                      ),
                    ),
              floatingActionButton: isMobile && widget.onUploadPressed != null
                  ? FloatingActionButton.extended(
                      onPressed: widget.isLoading ? null : widget.onUploadPressed,
                      backgroundColor: _accentCyan,
                      foregroundColor: _bgCanvas,
                      icon: const Icon(Icons.cloud_upload_outlined),
                      label: const Text(
                        'Upload',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    )
                  : null,
              body: SafeArea(
                child: Row(
                  children: <Widget>[
                    if (isDesktop)
                      Container(
                        width: 264,
                        decoration: const BoxDecoration(
                          color: _bgSurface,
                          border: Border(
                            right: BorderSide(color: _borderSubtle, width: 1),
                          ),
                        ),
                        child: _buildSidebar(
                          context,
                          primaryAccent: primaryAccent,
                          closeDrawerOnSelect: false,
                        ),
                      ),
                    Expanded(
                      child: Column(
                        children: <Widget>[
                          _buildTopBar(
                            context,
                            isDesktop: isDesktop,
                            isMobile: isMobile,
                            primaryAccent: primaryAccent,
                          ),
                          _buildToolbar(
                            context,
                            isMobile: isMobile,
                            primaryAccent: primaryAccent,
                          ),
                          Expanded(
                            child: _buildMainContent(
                              context,
                              isMobile: isMobile,
                              primaryAccent: primaryAccent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSidebar(
    BuildContext context, {
    required Color primaryAccent,
    required bool closeDrawerOnSelect,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            header: true,
            label: 'FOGGO Cloud Drive',
            child: Row(
              children: <Widget>[
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: <Color>[_accentCyan, _accentBlue],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.cloud_done_outlined,
                    color: _bgCanvas,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'FOGGO',
                      style: TextStyle(
                        color: _textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      'Cloud Drive',
                      style: TextStyle(
                        color: _textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 44,
            child: FilledButton.icon(
              onPressed: widget.isLoading ? null : widget.onUploadPressed,
              style: FilledButton.styleFrom(
                backgroundColor: _accentCyan,
                foregroundColor: _bgCanvas,
                disabledBackgroundColor: _bgSurfaceElevated,
                disabledForegroundColor: _textSecondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.cloud_upload_outlined, size: 18),
              label: const Text(
                'Upload files',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          if (widget.onCreateFolderPressed != null) ...<Widget>[
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: OutlinedButton.icon(
                onPressed:
                    widget.isLoading ? null : widget.onCreateFolderPressed,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _textPrimary,
                  side: const BorderSide(color: _borderSubtle),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.create_new_folder_outlined, size: 18),
                label: const Text('New folder'),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Expanded(
            child: ListView(
              children: WorkspaceSection.values.map((section) {
                final isSelected = widget.selectedSection == section;
                final label = _sectionLabel(section);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Semantics(
                    button: true,
                    selected: isSelected,
                    label: '$label navigation',
                    child: Material(
                      color: isSelected
                          ? _accentCyan.withValues(alpha: 0.14)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          widget.onSectionSelected?.call(section);
                          if (closeDrawerOnSelect &&
                              Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                _sectionIcon(section),
                                size: 20,
                                color: isSelected
                                    ? _accentCyan
                                    : _textSecondary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    color: isSelected
                                        ? _textPrimary
                                        : _textSecondary,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: _accentCyan,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          _buildStorageUnavailableCard(),
        ],
      ),
    );
  }

  Widget _buildStorageUnavailableCard() {
    return Semantics(
      container: true,
      label: '${widget.storageStatusMessage}. ${widget.storageStatusDetail}',
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _bgSurfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.storage_outlined,
                  size: 16,
                  color: _textSecondary,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Storage',
                    style: TextStyle(
                      color: _textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _bgCanvas,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: _borderSubtle),
                  ),
                  child: const Text(
                    'Unavailable',
                    style: TextStyle(
                      color: _textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: const LinearProgressIndicator(
                value: 0,
                minHeight: 6,
                backgroundColor: _bgCanvas,
                valueColor: AlwaysStoppedAnimation<Color>(_borderSubtle),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.storageStatusMessage,
              style: const TextStyle(
                color: _textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.storageStatusDetail,
              style: const TextStyle(
                color: _textSecondary,
                fontSize: 11,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context, {
    required bool isDesktop,
    required bool isMobile,
    required Color primaryAccent,
  }) {
    final user = widget.user;
    final isAuthenticated = user?.isAuthenticated ?? false;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 24,
        vertical: 14,
      ),
      decoration: const BoxDecoration(
        color: _bgSurface,
        border: Border(
          bottom: BorderSide(color: _borderSubtle, width: 1),
        ),
      ),
      child: Row(
        children: <Widget>[
          if (!isDesktop) ...<Widget>[
            IconButton(
              tooltip: 'Open navigation menu',
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              icon: const Icon(Icons.menu_rounded, color: _textPrimary),
            ),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Semantics(
                textField: true,
                label: 'Search files and folders',
                child: TextField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  onChanged: _handleSearchChanged,
                  style: const TextStyle(color: _textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: isMobile
                        ? 'Search files...'
                        : 'Search files and folders (Ctrl+K)',
                    hintStyle: const TextStyle(color: _textSecondary),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: _textSecondary,
                      size: 20,
                    ),
                    suffixIcon: _localSearchQuery.isNotEmpty
                        ? IconButton(
                            tooltip: 'Clear search',
                            onPressed: _clearSearch,
                            icon: const Icon(
                              Icons.close_rounded,
                              color: _textSecondary,
                              size: 18,
                            ),
                          )
                        : null,
                    filled: true,
                    fillColor: _bgCanvas,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: _borderSubtle),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: _borderSubtle),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(
                        color: _accentCyan,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          if (widget.onRefresh != null)
            IconButton(
              tooltip: 'Refresh workspace',
              onPressed: widget.isLoading ? null : widget.onRefresh,
              icon: const Icon(Icons.refresh_rounded, color: _textSecondary),
            ),
          if (!isMobile) const SizedBox(width: 8),
          if (isAuthenticated)
            Tooltip(
              message: user?.email ?? user?.displayName ?? 'Signed in',
              child: OutlinedButton.icon(
                onPressed: widget.onSignOutPressed,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _textPrimary,
                  side: const BorderSide(color: _borderSubtle),
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 10 : 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(
                  Icons.account_circle_outlined,
                  size: 18,
                  color: _accentCyan,
                ),
                label: Text(
                  isMobile
                      ? 'Account'
                      : (user?.displayName ?? user?.email ?? 'Signed in'),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
          else
            OutlinedButton.icon(
              onPressed: widget.onSignInPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: _textPrimary,
                side: const BorderSide(color: _borderSubtle),
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 10 : 14,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(
                Icons.lock_outline_rounded,
                size: 16,
                color: _textSecondary,
              ),
              label: Text(isMobile ? 'Sign in' : 'Not signed in'),
            ),
        ],
      ),
    );
  }

  Widget _buildToolbar(
    BuildContext context, {
    required bool isMobile,
    required Color primaryAccent,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 14 : 24,
        vertical: 12,
      ),
      decoration: const BoxDecoration(
        color: _bgCanvas,
        border: Border(
          bottom: BorderSide(color: _borderSubtle, width: 1),
        ),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          _buildBreadcrumbs(),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              PopupMenuButton<WorkspaceSortField>(
                tooltip: 'Sort by',
                color: _bgSurfaceElevated,
                onSelected: (field) {
                  setState(() {
                    _sortField = field;
                  });
                },
                itemBuilder: (context) => WorkspaceSortField.values
                    .map(
                      (field) => PopupMenuItem<WorkspaceSortField>(
                        value: field,
                        child: Row(
                          children: <Widget>[
                            Icon(
                              _sortField == field
                                  ? Icons.check_rounded
                                  : Icons.sort_rounded,
                              size: 16,
                              color: _sortField == field
                                  ? _accentCyan
                                  : _textSecondary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _sortFieldLabel(field),
                              style: const TextStyle(color: _textPrimary),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _bgSurface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _borderSubtle),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.sort_rounded,
                        size: 16,
                        color: _textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Sort: ${_sortFieldLabel(_sortField)}',
                        style: const TextStyle(
                          color: _textPrimary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: _sortDirection == WorkspaceSortDirection.ascending
                    ? 'Sort ascending'
                    : 'Sort descending',
                onPressed: _toggleSortDirection,
                style: IconButton.styleFrom(
                  backgroundColor: _bgSurface,
                  side: const BorderSide(color: _borderSubtle),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: Icon(
                  _sortDirection == WorkspaceSortDirection.ascending
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded,
                  size: 18,
                  color: _textPrimary,
                ),
              ),
              const SizedBox(width: 10),
              SegmentedButton<WorkspaceViewMode>(
                showSelectedIcon: false,
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith<Color>(
                    (states) => states.contains(WidgetState.selected)
                        ? _accentCyan.withValues(alpha: 0.16)
                        : _bgSurface,
                  ),
                  foregroundColor: WidgetStateProperty.resolveWith<Color>(
                    (states) => states.contains(WidgetState.selected)
                        ? _accentCyan
                        : _textSecondary,
                  ),
                  side: WidgetStateProperty.all(
                    const BorderSide(color: _borderSubtle),
                  ),
                ),
                segments: const <ButtonSegment<WorkspaceViewMode>>[
                  ButtonSegment<WorkspaceViewMode>(
                    value: WorkspaceViewMode.list,
                    icon: Icon(Icons.view_list_rounded, size: 18),
                    tooltip: 'List view',
                  ),
                  ButtonSegment<WorkspaceViewMode>(
                    value: WorkspaceViewMode.grid,
                    icon: Icon(Icons.grid_view_rounded, size: 18),
                    tooltip: 'Grid view',
                  ),
                ],
                selected: <WorkspaceViewMode>{_viewMode},
                onSelectionChanged: (selection) {
                  setState(() {
                    _viewMode = selection.first;
                  });
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBreadcrumbs() {
    final sectionTitle = _sectionLabel(widget.selectedSection);

    return Semantics(
      container: true,
      label: 'Current folder path',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: widget.breadcrumbs.isNotEmpty
                  ? () => widget.onSectionSelected?.call(widget.selectedSection)
                  : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  sectionTitle,
                  style: TextStyle(
                    color: widget.breadcrumbs.isEmpty
                        ? _textPrimary
                        : _textSecondary,
                    fontSize: 15,
                    fontWeight: widget.breadcrumbs.isEmpty
                        ? FontWeight.w600
                        : FontWeight.w500,
                  ),
                ),
              ),
            ),
            for (int i = 0; i < widget.breadcrumbs.length; i++) ...<Widget>[
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: _textSecondary,
              ),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: i == widget.breadcrumbs.length - 1
                    ? null
                    : () => widget.onBreadcrumbTap?.call(widget.breadcrumbs[i]),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Text(
                    widget.breadcrumbs[i].label,
                    style: TextStyle(
                      color: i == widget.breadcrumbs.length - 1
                          ? _textPrimary
                          : _textSecondary,
                      fontSize: 15,
                      fontWeight: i == widget.breadcrumbs.length - 1
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMainContent(
    BuildContext context, {
    required bool isMobile,
    required Color primaryAccent,
  }) {
    if (widget.isLoading) {
      return _buildLoadingState();
    }

    if (widget.errorMessage != null && widget.errorMessage!.trim().isNotEmpty) {
      return _buildErrorState(widget.errorMessage!.trim());
    }

    final items = _filteredAndSortedItems;
    if (items.isEmpty) {
      return _buildEmptyState();
    }

    if (_viewMode == WorkspaceViewMode.grid) {
      return _buildGridView(items, isMobile: isMobile);
    }

    return _buildListView(items, isMobile: isMobile);
  }

  Widget _buildLoadingState() {
    return Semantics(
      liveRegion: true,
      label: 'Loading workspace items',
      child: const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: _accentCyan,
                ),
              ),
              SizedBox(height: 16),
              Text(
                'Loading workspace...',
                style: TextStyle(
                  color: _textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Fetching your files and folders.',
                style: TextStyle(
                  color: _textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Semantics(
      liveRegion: true,
      label: 'Workspace error: $message',
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: _bgSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _errorRed.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _errorRed.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.error_outline_rounded,
                    color: _errorRed,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Unable to load workspace',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _textSecondary,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                if (widget.onRetry != null) ...<Widget>[
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: widget.onRetry,
                    style: FilledButton.styleFrom(
                      backgroundColor: _accentCyan,
                      foregroundColor: _bgCanvas,
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text(
                      'Try again',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final hasSearch = _localSearchQuery.trim().isNotEmpty;
    final title = hasSearch
        ? 'No matching items'
        : (widget.emptyStateTitle ??
            'No items in ${_sectionLabel(widget.selectedSection)}');
    final subtitle = hasSearch
        ? 'No files or folders match "${_localSearchQuery.trim()}".'
        : (widget.emptyStateSubtitle ??
            'Files and folders you upload or create will appear here.');

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: _bgSurfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _borderSubtle),
                ),
                child: Icon(
                  hasSearch
                      ? Icons.search_off_rounded
                      : Icons.folder_open_rounded,
                  color: _accentCyan,
                  size: 28,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _textSecondary,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              if (hasSearch)
                OutlinedButton(
                  onPressed: _clearSearch,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _textPrimary,
                    side: const BorderSide(color: _borderSubtle),
                  ),
                  child: const Text('Clear search'),
                )
              else if (widget.onUploadPressed != null)
                FilledButton.icon(
                  onPressed: widget.onUploadPressed,
                  style: FilledButton.styleFrom(
                    backgroundColor: _accentCyan,
                    foregroundColor: _bgCanvas,
                  ),
                  icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                  label: const Text(
                    'Upload files',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildListView(
    List<WorkspaceItem> items, {
    required bool isMobile,
  }) {
    return ListView.separated(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 24,
        vertical: 16,
      ),
      itemCount: items.length + 1,
      separatorBuilder: (_, index) => const Divider(
        height: 1,
        color: _borderSubtle,
      ),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: <Widget>[
                const Expanded(
                  flex: 5,
                  child: Text(
                    'Name',
                    style: TextStyle(
                      color: _textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (!isMobile) ...<Widget>[
                  const Expanded(
                    flex: 2,
                    child: Text(
                      'Modified',
                      style: TextStyle(
                        color: _textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(
                    width: 96,
                    child: Text(
                      'Size',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: _textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 84),
              ],
            ),
          );
        }

        final item = items[index - 1];
        return Semantics(
          button: true,
          label:
              '${item.isFolder ? 'Folder' : 'File'} ${item.name}, size ${_formatBytes(item.sizeBytes)}, modified ${_formatDate(item.updatedAt)}',
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onItemTap != null
                  ? () => widget.onItemTap!(item)
                  : null,
              hoverColor: _bgSurfaceElevated.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      flex: 5,
                      child: Row(
                        children: <Widget>[
                          Icon(
                            _itemIcon(item),
                            size: 20,
                            color: item.isFolder ? _accentCyan : _accentBlue,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: _textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                if (isMobile)
                                  Text(
                                    '${_formatDate(item.updatedAt)} • ${item.isFolder ? 'Folder' : _formatBytes(item.sizeBytes)}',
                                    style: const TextStyle(
                                      color: _textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isMobile) ...<Widget>[
                      Expanded(
                        flex: 2,
                        child: Text(
                          _formatDate(item.updatedAt),
                          style: const TextStyle(
                            color: _textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 96,
                        child: Text(
                          item.isFolder ? '—' : _formatBytes(item.sizeBytes),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            color: _textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                    SizedBox(
                      width: 84,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: <Widget>[
                          if (!item.isFolder && widget.onItemDownload != null)
                            IconButton(
                              tooltip: 'Download ${item.name}',
                              onPressed: () => widget.onItemDownload!(item),
                              icon: const Icon(
                                Icons.download_outlined,
                                size: 18,
                                color: _textSecondary,
                              ),
                            ),
                          if (widget.onItemDelete != null)
                            IconButton(
                              tooltip: 'Delete ${item.name}',
                              onPressed: () => widget.onItemDelete!(item),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: _textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGridView(
    List<WorkspaceItem> items, {
    required bool isMobile,
  }) {
    return GridView.builder(
      padding: EdgeInsets.all(isMobile ? 14 : 24),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 240,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 1.18,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return Semantics(
          button: true,
          label:
              '${item.isFolder ? 'Folder' : 'File'} ${item.name}, size ${_formatBytes(item.sizeBytes)}',
          child: Material(
            color: _bgSurface,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: widget.onItemTap != null
                  ? () => widget.onItemTap!(item)
                  : null,
              borderRadius: BorderRadius.circular(12),
              hoverColor: _bgSurfaceElevated,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: _bgSurfaceElevated,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            _itemIcon(item),
                            color: item.isFolder ? _accentCyan : _accentBlue,
                            size: 22,
                          ),
                        ),
                        const Spacer(),
                        if (!item.isFolder && widget.onItemDownload != null)
                          IconButton(
                            tooltip: 'Download ${item.name}',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => widget.onItemDownload!(item),
                            icon: const Icon(
                              Icons.download_outlined,
                              size: 18,
                              color: _textSecondary,
                            ),
                          ),
                        if (widget.onItemDelete != null)
                          IconButton(
                            tooltip: 'Delete ${item.name}',
                            visualDensity: VisualDensity.compact,
                            onPressed: () => widget.onItemDelete!(item),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: _textSecondary,
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${item.isFolder ? 'Folder' : _formatBytes(item.sizeBytes)} • ${_formatDate(item.updatedAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}