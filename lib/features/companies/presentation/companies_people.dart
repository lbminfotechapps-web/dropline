import 'package:dropline/core/theme/app_theme.dart';
import 'package:dropline/core/theme/appcolors.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dropline/core/di/global_di.dart';
import 'package:dropline/core/secure_storage/secure_storage.dart';
import 'bloc/sub_company_bloc.dart';
import 'bloc/sub_company_event.dart';
import 'bloc/sub_company_state.dart';
import 'company_team_invitation.dart';
import 'package:flutter/material.dart';
import 'add_compnies.dart';
import '../domain/entities/company_entity.dart';
import 'invite_people.dart';

class CompaniesPeoplePage extends StatefulWidget {
  const CompaniesPeoplePage({
    super.key,
    this.projectId = '',
    this.companyId = '',
    this.projectName = 'Laxmi Gauri',
    this.companyName = 'Apex Build',
    this.onInvitePeople,
  });

  final String projectId;
  final String companyId;
  final String projectName;
  final String companyName;
  final VoidCallback? onInvitePeople;

  @override
  State<CompaniesPeoplePage> createState() => _CompaniesPeoplePageState();
}

class _CompaniesPeoplePageState extends State<CompaniesPeoplePage> {
  Color get _background => context.backgroundColor(AppColors.background);
  Color get _surface => context.surfaceColor(AppColors.surface);
  Color get _field => context.surfaceColor(AppColors.inputBackground);
  Color get _border => context.borderColor(AppColors.border);
  Color get _muted => context.mutedColor(AppColors.textSecondary);
  Color get _text => context.foregroundColor(AppColors.textPrimary);
  Color get _accent => context.accentColor(AppColors.primary);
  Color get _onAccent => WhiteAppTheme.isEnabled(context)
      ? Theme.of(context).colorScheme.onPrimary
      : AppColors.primaryText;

  bool _showCompanies = true;
  String _query = '';
  String _peopleCompanyId = '';
  final _invitedMembers = <String, List<CompanyTeamMember>>{};

  String? _companiesLoadError;

  Iterable<CompanyEntity> _listedCompanies(SubCompanyState state) {
    if (state is! GetCompanySuccess) return const [];
    return state.companies.where(
      (company) =>
          company.companyId.isNotEmpty && company.companyId != widget.companyId,
    );
  }

  CompanyEntity? get _peopleCompany {
    for (final company in _listedCompanies(_companiesBloc.state)) {
      if (company.companyId == _peopleCompanyId) return company;
    }
    return null;
  }

  final _searchController = TextEditingController();
  late final SubCompanyBloc _companiesBloc;

  @override
  void initState() {
    super.initState();
    _companiesBloc = sl<SubCompanyBloc>();
    _loadCompanies();
  }

  Future<void> _loadCompanies() async {
    setState(() => _companiesLoadError = null);
    try {
      final userId = await sl<SecureStorage>().getUserId();
      if (!mounted) return;
      if (userId.trim().isEmpty) {
        setState(() => _companiesLoadError = 'Sign in to load companies.');
        return;
      }
      _companiesBloc.add(GetCompanyEvent(loginUserId: userId));
    } catch (_) {
      if (mounted) {
        setState(() => _companiesLoadError = 'Could not load companies.');
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _companiesBloc.close();
    super.dispose();
  }

  Future<void> _addCompany() async {
    await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => AddCompaniesPage(
          projectId: widget.projectId,
          companyId: widget.companyId,
          projectName: widget.projectName,
          companyName: widget.companyName,
        ),
      ),
    );
    if (mounted) _loadCompanies();
  }

  void _invitePeople() {
    final company = _peopleCompany;
    if (company == null && _peopleCompanyId.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select an available company to invite people.'),
        ),
      );
      return;
    }
    final onInvitePeople = widget.onInvitePeople;
    if (company == null && onInvitePeople != null) {
      onInvitePeople();
      return;
    }
    final id = company?.companyId ?? '';
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => InvitePeoplePage(
          companyId: company?.companyId ?? widget.companyId,
          projectId: widget.projectId,
          companyName: company?.companyName ?? widget.companyName,
          projectName: widget.projectName,
          onInvited: (members) {
            if (!mounted) return;
            setState(() => (_invitedMembers[id] ??= []).addAll(members));
          },
        ),
      ),
    );
  }

  void _showPeople([CompanyEntity? company]) {
    setState(() {
      _peopleCompanyId = company?.companyId ?? '';
      _showCompanies = false;
    });
  }

  void _viewInvite(CompanyTeamMember member, CompanyEntity? company) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CompanyTeamInvitationPage(
          companyId: company?.companyId ?? widget.companyId,
          projectId: widget.projectId,
          companyName: company?.companyName ?? widget.companyName,
          projectName: widget.projectName,
          members: [member],
        ),
      ),
    );
  }

  Text _label(
    String value, {
    double size = 11,
    Color? color,
    FontWeight weight = FontWeight.w400,
  }) => Text(
    value,
    style: TextStyle(fontSize: size, color: color ?? _text, fontWeight: weight),
  );

  Widget _tabs() => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: _field,
      border: Border.all(color: _border),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      children: [
        for (final companies in [true, false])
          Expanded(
            child: Semantics(
              selected: _showCompanies == companies,
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: _showCompanies == companies
                      ? _surface
                      : null,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(7),
                  ),
                ),
                onPressed: () => setState(() => _showCompanies = companies),
                child: _label(
                  companies ? 'Companies' : 'People',
                  color: _showCompanies == companies ? _accent : _muted,
                  weight: _showCompanies == companies
                      ? FontWeight.w600
                      : FontWeight.w400,
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _companyCard({
    required String name,
    String? description,
    String id = '',
    VoidCallback? onPeople,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    padding: const EdgeInsets.fromLTRB(10, 11, 10, 12),
    decoration: BoxDecoration(
      color: _surface,
      border: Border.all(color: _border),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 30,
              height: 32,
              decoration: BoxDecoration(
                color: _field,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // _label(name, size: 13, weight: FontWeight.w600),
                  if (id.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    _label(id, size: 9, color: _muted),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (description != null) ...[
          const SizedBox(height: 8),
          _label(description, size: 10, color: _muted),
        ],
        if (onPeople != null) ...[
          const SizedBox(height: 7),
          Divider(height: 1, color: _border),
          const SizedBox(height: 3),
          _cardAction('People', onPeople),
        ],
      ],
    ),
  );

  Widget _cardAction(String label, VoidCallback onPressed) => TextButton(
    style: TextButton.styleFrom(
      minimumSize: const Size(0, 30),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    onPressed: onPressed,
    child: _label(label, size: 10, color: _accent),
  );

  Widget _companyList(SubCompanyState state) {
    bool matches(String value) => value.toLowerCase().contains(_query);
    final showOwner =
        widget.companyName.trim().isNotEmpty && matches(widget.companyName);
    final error =
        _companiesLoadError ??
        (state is SubCompanyError ? state.message : null);
    final loading =
        error == null &&
        (state is SubCompanyLoading || state is SubCompanyInitial);
    final companies = _listedCompanies(state)
        .where(
          (company) =>
              matches(company.companyName) || matches(company.companyId),
        )
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _label('Project companies', weight: FontWeight.w600),
            if (!loading && error == null)
              _label(
                '${companies.length + (showOwner ? 1 : 0)}',
                size: 10,
                color: _muted,
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (showOwner)
          _companyCard(
            name: widget.companyName,
            description: 'Main contractor · Project owner’s company',
            onPeople: _showPeople,
          ),
        if (loading)
          const Center(child: CircularProgressIndicator())
        else if (error != null) ...[
          _label(error, color: _muted),
          Align(
            alignment: Alignment.centerLeft,
            child: _cardAction('Retry', _loadCompanies),
          ),
        ] else if (companies.isEmpty && !showOwner)
          _label(
            _query.isEmpty
                ? 'No project companies found'
                : 'No matching companies',
            color: _muted,
          )
        else
          for (final company in companies)
            _companyCard(
              name: company.companyName,
              id: company.companyId,
              onPeople: () => _showPeople(company),
            ),
        Padding(
          padding: const EdgeInsets.only(left: 5, top: 3),
          child: Text(
            'One company ID across all projects.',
            style: TextStyle(fontSize: 10, color: _muted),
          ),
        ),
      ],
    );
  }

  Widget _peopleList(SubCompanyState state, OutlineInputBorder border) {
    final companies = <String, CompanyEntity>{
      for (final company in _listedCompanies(state)) company.companyId: company,
    };
    final company = companies[_peopleCompanyId];
    final members = _invitedMembers[company?.companyId ?? ''] ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('Company', weight: FontWeight.w600),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          key: ValueKey(company?.companyId ?? ''),
          initialValue: company?.companyId ?? '',
          isExpanded: true,
          dropdownColor: _surface,
          style: TextStyle(fontSize: 13, color: _text),
          items: [
            DropdownMenuItem(
              value: '',
              child: Text(
                '${widget.companyName} · Your company',
                overflow: TextOverflow.ellipsis,
              ),
            ),
            for (final entry in companies.entries)
              DropdownMenuItem(
                value: entry.key,
                child: Text(
                  entry.value.companyName,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (id) => _showPeople(companies[id]),
          decoration: InputDecoration(
            filled: true,
            fillColor: _surface,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 9,
            ),
            border: border,
            enabledBorder: border,
          ),
        ),
        if (_companiesLoadError != null || state is SubCompanyError)
          Align(
            alignment: Alignment.centerLeft,
            child: _cardAction('Retry loading companies', _loadCompanies),
          ),
        const SizedBox(height: 15),
        if (company != null) ...[
          Row(
            children: [
              Expanded(
                child: _label(
                  '${company.companyName} team',
                  weight: FontWeight.w600,
                ),
              ),
              if (members.isNotEmpty)
                _label('${members.length}', size: 10, color: _muted),
            ],
          ),
          const SizedBox(height: 8),
        ],
        for (final member in members) _personCard(member, company),
        Padding(
          padding: const EdgeInsets.fromLTRB(5, 12, 5, 0),
          child: _label(
            'Access starts after the invitation is accepted.',
            size: 10,
            color: _muted,
          ),
        ),
      ],
    );
  }

  Widget _personCard(CompanyTeamMember member, CompanyEntity? company) {
    final initials = member.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: _surface,
        border: Border.all(color: _border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: context.selectedColor(AppColors.inputBackground),
            child: _label(initials, size: 9, color: _accent),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label(member.name, size: 12, weight: FontWeight.w600),
                const SizedBox(height: 3),
                _label(member.role, size: 10, color: _muted),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.circle,
                    size: 5,
                    color: context.mutedColor(AppColors.primary),
                  ),
                  const SizedBox(width: 4),
                  _label('Invited', size: 9, color: _muted),
                ],
              ),
              _cardAction('View invite', () => _viewInvite(member, company)),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final searchBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: BorderSide(color: _border),
    );

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _showCompanies ? 'Companies & people' : 'People',
              style: TextStyle(
                fontSize: _showCompanies ? 16 : 21,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (!_showCompanies && widget.projectName.isNotEmpty)
              _label(widget.projectName, size: 10, color: _muted),
          ],
        ),
        toolbarHeight: 48,
        foregroundColor: _text,
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        minimum: const EdgeInsets.fromLTRB(15, 0, 15, 10),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                _tabs(),
                const SizedBox(height: 15),
                Expanded(
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      if (_showCompanies) ...[
                        TextField(
                          controller: _searchController,
                          cursorColor: _accent,
                          onChanged: (value) => setState(
                            () => _query = value.trim().toLowerCase(),
                          ),
                          style: TextStyle(fontSize: 13, color: _text),
                          decoration: InputDecoration(
                            hintText: 'Company name or Dropline ID',
                            hintStyle: TextStyle(fontSize: 13, color: _muted),
                            isDense: true,
                            filled: true,
                            fillColor: _field,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            border: searchBorder,
                            enabledBorder: searchBorder,
                            focusedBorder: searchBorder.copyWith(
                              borderSide: BorderSide(color: _accent),
                            ),
                          ),
                        ),
                        const SizedBox(height: 13),
                        BlocBuilder<SubCompanyBloc, SubCompanyState>(
                          bloc: _companiesBloc,
                          builder: (_, state) => _companyList(state),
                        ),
                      ] else
                        BlocBuilder<SubCompanyBloc, SubCompanyState>(
                          bloc: _companiesBloc,
                          builder: (_, state) =>
                              _peopleList(state, searchBorder),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: _onAccent,
                    minimumSize: const Size(0, 40),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: _showCompanies ? _addCompany : _invitePeople,
                  child: Text(_showCompanies ? 'Add company' : 'Invite person'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
