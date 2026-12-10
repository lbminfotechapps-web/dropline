import 'package:dropline/core/api_constant/api_client.dart';
import 'package:dropline/features/certificate/domain/entity/certificate_entity.dart';
import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:dropline/core/utility/widgets/appbar.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'package:dropline/features/certificate/presentation/bloc/certificate_bloc.dart';
import 'package:dropline/features/certificate/presentation/bloc/certificate_event.dart';
import 'package:dropline/features/certificate/presentation/bloc/certificate_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

enum CertificateFilter { All, Expired, Expiring }

class CertificatesScreen extends StatefulWidget {
  const CertificatesScreen({super.key, this.onAddCertificate});

  final VoidCallback? onAddCertificate;

  @override
  State<CertificatesScreen> createState() => _CertificatesScreenState();
}

class _CertificatesScreenState extends State<CertificatesScreen> {
  final TextEditingController _searchController = TextEditingController();

  CertificateFilter _selectedFilter = CertificateFilter.All;
  bool _selectionMode = false;
  String _searchText = '';

  bool _loading = true;
  List<CertificateEntity> _certificates = [];
  String? _loadError;
  int _loadSequence = 0;
  bool _sharing = false;

  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _loadCertificates();

    _searchController.addListener(() {
      setState(() {
        _searchText = _searchController.text.trim().toLowerCase();
      });
    });
  }

  Future<void> _loadCertificates() async {
    final sequence = ++_loadSequence;
    final filter = _selectedFilter;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final userId = await sl<SecureStorage>().getUserId();
      if (!mounted || sequence != _loadSequence) return;
      context.read<Areabloc>().add(
        GetCertificateEvent(userId: userId, type: filter.name),
      );
    } catch (_) {
      if (!mounted || sequence != _loadSequence) return;
      setState(() {
        _loading = false;
        _loadError = 'Unable to load certificates.';
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CertificateEntity> get _filteredCertificates {
    return _certificates.where((certificate) {
      final matchesSearch =
          certificate.certificateName.toLowerCase().contains(_searchText) ||
          certificate.certificateId.toLowerCase().contains(_searchText);

      return matchesSearch;
    }).toList();
  }

  void _toggleSelectionMode() {
    setState(() {
      _selectionMode = !_selectionMode;

      if (!_selectionMode) {
        _selectedIds.clear();
      }
    });
  }

  String _documentUrl(String file) {
    final path = file.trim();
    if (path.isEmpty) return '';
    final uri = Uri.tryParse(path);
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      return path;
    }
    return '${ApiClient.documentBaseUrl}${path.replaceFirst(RegExp(r'^/+'), '')}';
  }

  Future<void> _shareSelected() async {
    final selected = _certificates
        .where((item) => _selectedIds.contains(item.certificateId))
        .toList();
    if (selected.isEmpty || _sharing) return;
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    setState(() => _sharing = true);
    try {
      final directory = await getTemporaryDirectory();
      final files = <XFile>[];
      final dio = Dio();
      for (var i = 0; i < selected.length; i++) {
        final url = _documentUrl(selected[i].certificateFile);
        if (url.isEmpty)
          throw Exception('A selected certificate has no document.');
        final uri = Uri.parse(url);
        final name = uri.pathSegments.isEmpty
            ? 'document'
            : uri.pathSegments.last;
        final safeName = name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
        final path =
            '${directory.path}/certificate_${DateTime.now().microsecondsSinceEpoch}_${i}_$safeName';
        await dio.download(url, path);
        files.add(XFile(path));
      }
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(files: files, sharePositionOrigin: origin),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to share the selected documents. Please try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<Areabloc, Certificatestate>(
      listener: (context, state) {
        if (state.status == CertificateStatus.success) {
          setState(() {
            _loading = false;
            _loadError = null;
            _certificates = List.of(state.certificates);
          });
        } else if (state.status == CertificateStatus.failure) {
          setState(() {
            _loading = false;
            _loadError = state.errorMessage ?? 'Unable to load certificates.';
          });
        }
      },
      child: Scaffold(
        backgroundColor: context.backgroundColor(AppColors.background),

        appBar: CustomAppBar(
          title: 'Certificates',
          // Use the CustomAppBar actions parameter.
          actions: [
            TextButton(
              onPressed: _toggleSelectionMode,
              child: Text(
                _selectionMode ? 'Cancel' : 'Select',
                style: TextStyle(
                  color: context.accentColor(AppColors.certificatePrimary),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),

        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              children: [
                _buildSearchField(),

                const SizedBox(height: 16),

                _buildFilters(),

                const SizedBox(height: 16),

                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _loadError != null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_loadError!),
                              TextButton(
                                onPressed: _loadCertificates,
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        )
                      : _filteredCertificates.isEmpty
                      ? _buildEmptyState()
                      : _buildCertificateList(),
                ),

                const SizedBox(height: 12),

                _buildBottomButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------
  // SEARCH FIELD
  // ----------------------------------------------------

  Widget _buildSearchField() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: context.surfaceColor(AppColors.certificateSurface),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.borderColor(AppColors.certificateBorder),
        ),
      ),
      child: TextField(
        controller: _searchController,
        style: TextStyle(
          fontSize: 14,
          color: context.foregroundColor(AppColors.certificateTextPrimary),
        ),
        cursorColor: AppColors.certificatePrimary,
        decoration: InputDecoration(
          hintText: 'Search certificates',
          hintStyle: TextStyle(
            color: context.mutedColor(AppColors.certificateTextSecondary),
            fontSize: 14,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 23,
            color: context.linkColor(AppColors.certificateIcon),
          ),
          suffixIcon: _searchText.isNotEmpty
              ? IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    color: context.linkColor(AppColors.certificateIcon),
                    size: 19,
                  ),
                  onPressed: _searchController.clear,
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
        ),
      ),
    );
  }

  // ----------------------------------------------------
  // FILTER TABS
  // ----------------------------------------------------

  Widget _buildFilters() {
    return Row(
      children: [
        _filterButton(title: 'All', filter: CertificateFilter.All),

        const SizedBox(width: 8),

        _filterButton(title: 'Expiring', filter: CertificateFilter.Expiring),

        const SizedBox(width: 8),

        _filterButton(title: 'Expired', filter: CertificateFilter.Expired),
      ],
    );
  }

  Widget _filterButton({
    required String title,
    required CertificateFilter filter,
  }) {
    final selected = _selectedFilter == filter;

    return Expanded(
      child: InkWell(
        onTap: () {
          if (_loading || filter == _selectedFilter) return;
          setState(() {
            _selectedFilter = filter;
            _selectedIds.clear();
          });
          _loadCertificates();
        },
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 37,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? AppColors.certificatePrimary
                : context.surfaceColor(AppColors.certificateSurface),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.certificatePrimary
                  : context.borderColor(AppColors.certificateBorder),
            ),
          ),
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w500 : FontWeight.w500,
              color: selected
                  ? AppColors.certificateButtonText
                  : context.foregroundColor(AppColors.certificateTextPrimary),
            ),
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------
  // EMPTY STATE
  // ----------------------------------------------------

  Widget _buildEmptyState() {
    final hasSearch = _searchText.isNotEmpty;

    final isTrulyEmpty = _certificates.isEmpty;

    final title = isTrulyEmpty
        ? 'No certificates yet'
        : hasSearch
        ? 'No matching certificates'
        : 'No certificates in this category';

    final subtitle = isTrulyEmpty
        ? 'Add a PDF or photo to start.'
        : hasSearch
        ? 'Try searching with a different name.'
        : 'Try another filter to see your certificates.';

    return Center(
      child: Transform.translate(
        offset: const Offset(0, -26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.description_outlined,
              color: context.linkColor(AppColors.certificateIcon),
              size: 48,
            ),

            const SizedBox(height: 22),

            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.foregroundColor(
                  AppColors.certificateTextPrimary,
                ),
                fontSize: 19,
                fontWeight: FontWeight.w500,
              ),
            ),

            const SizedBox(height: 16),

            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.mutedColor(AppColors.certificateTextSecondary),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------
  // CERTIFICATE LIST
  // ----------------------------------------------------

  Widget _buildCertificateList() {
    final items = _filteredCertificates;

    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        final isSelected = _selectedIds.contains(item.certificateId);
        final documentUrl = _documentUrl(item.certificateFile);
        final imagePath = (Uri.tryParse(documentUrl)?.path ?? '').toLowerCase();
        final isImage = RegExp(
          r'\.(jpg|jpeg|png|gif|webp)$',
        ).hasMatch(imagePath);

        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            if (_selectionMode) {
              setState(() {
                if (isSelected) {
                  _selectedIds.remove(item.certificateId);
                } else {
                  _selectedIds.add(item.certificateId);
                }
              });
            } else {
              if (documentUrl.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('No document is available.')),
                );
                return;
              }
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _CertificateDocumentPage(
                    title: item.certificateName,
                    url: documentUrl,
                    isImage: isImage,
                  ),
                ),
              );
            }
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.surfaceColor(AppColors.certificateSurface),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: context.borderColor(AppColors.certificateBorder),
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: isImage
                        ? Image.network(
                            documentUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.broken_image_outlined,
                              color: context.linkColor(
                                AppColors.certificateIcon,
                              ),
                            ),
                          )
                        : Icon(
                            Icons.description_outlined,
                            size: 28,
                            color: context.linkColor(AppColors.certificateIcon),
                          ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.certificateName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.foregroundColor(
                            AppColors.certificateTextPrimary,
                          ),
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.issuedBy.isEmpty
                            ? 'ID: ${item.certificateId}'
                            : 'Issued by: ${item.issuedBy}',
                        style: TextStyle(
                          color: context.mutedColor(
                            AppColors.certificateTextSecondary,
                          ),
                          fontSize: 11,
                        ),
                      ),
                      if (item.expiryDate.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Expiry: ${item.expiryDate}',
                          style: TextStyle(
                            color: context.mutedColor(
                              AppColors.certificateTextSecondary,
                            ),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                if (_selectionMode)
                  Icon(
                    isSelected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: isSelected
                        ? context.accentColor(AppColors.certificatePrimary)
                        : context.linkColor(AppColors.certificateIcon),
                  )
                else
                  Icon(
                    Icons.chevron_right_rounded,
                    color: context.linkColor(AppColors.certificateIcon),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ----------------------------------------------------
  // BOTTOM BUTTON
  // ----------------------------------------------------

  Widget _buildBottomButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _selectionMode
            ? (_selectedIds.isEmpty || _sharing ? null : _shareSelected)
            : () async {
                final result = await context.push('/addCertifiate');
                if (result != null && mounted) _loadCertificates();
              },

        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.certificatePrimary,
          foregroundColor: AppColors.certificateButtonText,
          disabledBackgroundColor: AppColors.certificatePrimary,
          disabledForegroundColor: AppColors.certificateButtonText,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        icon: Icon(
          _selectionMode ? Icons.share_outlined : Icons.add_rounded,
          size: 22,
        ),
        label: Text(
          _sharing
              ? 'Preparing documents...'
              : _selectionMode
              ? 'Share selected (${_selectedIds.length})'
              : 'Add Certificate',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

class _CertificateDocumentPage extends StatefulWidget {
  const _CertificateDocumentPage({
    required this.title,
    required this.url,
    required this.isImage,
  });

  final String title;
  final String url;
  final bool isImage;

  @override
  State<_CertificateDocumentPage> createState() =>
      _CertificateDocumentPageState();
}

class _CertificateDocumentPageState extends State<_CertificateDocumentPage> {
  bool _failed = false;

  @override
  Widget build(BuildContext context) {
    final isPdf = (Uri.tryParse(widget.url)?.path ?? '').toLowerCase().endsWith(
      '.pdf',
    );
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _failed || (!widget.isImage && !isPdf)
          ? const Center(child: Text('Unable to display this document.'))
          : widget.isImage
          ? Center(
              child: InteractiveViewer(
                child: Image.network(
                  widget.url,
                  errorBuilder: (_, __, ___) =>
                      const Text('Unable to load this document.'),
                ),
              ),
            )
          : SfPdfViewer.network(
              widget.url,
              onDocumentLoadFailed: (_) => setState(() => _failed = true),
            ),
    );
  }
}
