import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:jaidem/core/data/injection.dart';
import 'package:jaidem/core/localization/app_localizations.dart';
import 'package:jaidem/core/network/dio_network.dart';
import 'package:jaidem/core/utils/constants/api_const.dart';
import 'package:jaidem/core/utils/constants/app_constants.dart';
import 'package:jaidem/core/utils/style/app_colors.dart';
import 'package:jaidem/features/projects/data/models/project_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:jaidem/core/utils/helpers/html_text.dart';

class ProjectDetailPage extends StatefulWidget {
  final ProjectModel project;

  const ProjectDetailPage({super.key, required this.project});

  @override
  State<ProjectDetailPage> createState() => _ProjectDetailPageState();
}

class _ProjectDetailPageState extends State<ProjectDetailPage> {
  bool _isInterested = false;
  int? _interestId;
  bool _isLoading = true;
  bool _isToggling = false;
  int _interestedCount = 0;
  bool _changed = false;
  late ProjectModel _project;
  bool _refreshing = false;
  bool _loadError = false;

  @override
  void initState() {
    super.initState();
    _project = widget.project;
    _interestedCount = widget.project.interestedCount;
    _refresh();
    _checkInterestStatus();
  }

  Future<void> _checkInterestStatus() async {
    try {
      final userId = sl<SharedPreferences>().getString(AppConstants.userId);
      if (userId == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final response = await DioNetwork.appAPI.get(
        '${ApiConst.baseUrl}${ApiConst.projectInterested}',
        queryParameters: {
          'project': widget.project.id,
          'jaidemchi': userId,
        },
      );

      if (response.statusCode == 200 && mounted) {
        final results = response.data['results'] as List? ?? [];
        setState(() {
          if (results.isNotEmpty) {
            _isInterested = true;
            _interestId = results.first['id'] as int;
          }
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleInterest() async {
    if (_isToggling) return;
    setState(() => _isToggling = true);

    try {
      if (_isInterested && _interestId != null) {
        // Remove interest
        await DioNetwork.appAPI.delete(
          '${ApiConst.baseUrl}${ApiConst.projectInterested}$_interestId/',
        );
        if (mounted) {
          setState(() {
            _isInterested = false;
            _interestId = null;
            _interestedCount--;
            _changed = true;
          });
        }
      } else {
        // Express interest
        final response = await DioNetwork.appAPI.post(
          '${ApiConst.baseUrl}${ApiConst.projectInterested}',
          data: {
            'project': widget.project.id,
            'jaidemchi': int.tryParse(
                    sl<SharedPreferences>().getString(AppConstants.userId) ??
                        '') ??
                0,
          },
        );
        if ((response.statusCode == 200 || response.statusCode == 201) &&
            mounted) {
          setState(() {
            _isInterested = true;
            _interestId = response.data['id'] as int;
            _interestedCount++;
            _changed = true;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${context.tr('error')}: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isToggling = false);
    }
  }

  String _stripHtml(String html) =>
      htmlToPlainText(html, paragraphBreak: '\n\n');

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  Future<void> _refresh() async {
    setState(() {
      _refreshing = true;
      _loadError = false;
    });
    try {
      final response = await DioNetwork.appAPI.get(
        '${ApiConst.baseUrl}${ApiConst.projects}${widget.project.id}/',
      );
      final project =
          ProjectModel.fromJson(response.data as Map<String, dynamic>);
      if (mounted) {
        setState(() {
          _project = project;
          _interestedCount = project.interestedCount;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadError = true);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  String get _language => Localizations.localeOf(context).languageCode;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      initialIndex: 1,
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          title: Text(context.tr('projects')),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).pop(_changed),
          ),
          actions: [
            IconButton(
                onPressed: _refreshing ? null : _refresh,
                tooltip: context.tr('reload'),
                icon: const Icon(Icons.refresh))
          ],
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _project.localizedTitle(_language),
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w700),
                )),
          ),
          if (_interestedCount > 0)
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 8),
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('$_interestedCount ${context.tr('interested')}',
                      style: TextStyle(color: AppColors.primary))),
            ),
          if (_refreshing) const LinearProgressIndicator(minHeight: 2),
          if (_loadError)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                Expanded(child: Text(context.tr('project_load_error'))),
                TextButton(
                    onPressed: _refresh, child: Text(context.tr('retry'))),
              ]),
            ),
          TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: AppColors.primary,
              indicatorColor: AppColors.primary,
              tabs: [
                'project_team',
                'project_initiatives',
                'project_news',
                'project_contacts'
              ].map((key) => Tab(text: context.tr(key))).toList()),
          Expanded(
              child: TabBarView(children: [
            _scroll(_team()),
            _scroll(_initiatives()),
            _scroll(_news()),
            _scroll(_contacts()),
          ])),
          SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: _buildInterestedButton(),
              )),
        ]),
      ),
    );
  }

  Widget _scroll(List<Widget> children) => RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
            padding: const EdgeInsets.all(16),
            physics: const AlwaysScrollableScrollPhysics(),
            children: children),
      );

  Widget _empty(String key) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(
            child: Text(context.tr(key),
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600))),
      );

  List<Widget> _team() => _project.team.isEmpty
      ? [_empty('project_team_empty')]
      : _project.team
          .map((person) => Card(
                  child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        CircleAvatar(
                            radius: 28,
                            backgroundColor:
                                AppColors.primary.withValues(alpha: .1),
                            child: person.photo.isEmpty
                                ? const Icon(Icons.person_outline)
                                : ClipOval(
                                    child: Image.network(person.photo,
                                        width: 56,
                                        height: 56,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(Icons.person_outline)))),
                        const SizedBox(width: 12),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(person.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16)),
                              if (person.role.isNotEmpty) Text(person.role),
                            ])),
                      ]),
                      if (person.bio.isNotEmpty)
                        Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(_stripHtml(person.bio))),
                    ]),
              )))
          .toList();

  List<Widget> _initiatives() => [
        if (_project.images.isNotEmpty) ...[
          SizedBox(
              height: 190,
              child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: PageView(
                      children: _project.images
                          .map((url) => Image.network(url,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  _buildImagePlaceholder()))
                          .toList()))),
          const SizedBox(height: 16),
        ],
        if (_project.localizedText(_language).trim().isNotEmpty) ...[
          Text(_stripHtml(_project.localizedText(_language)),
              style: const TextStyle(fontSize: 15, height: 1.6)),
          const SizedBox(height: 20),
        ],
        if (_project.initiatives.isEmpty)
          _empty('project_initiatives_empty')
        else
          ..._project.initiatives.map((entry) => _entry(entry, false)),
      ];

  List<Widget> _news() => _project.news.isEmpty
      ? [_empty('project_news_empty')]
      : _project.news.map((entry) => _entry(entry, true)).toList();

  Widget _entry(ProjectEntry entry, bool showDate) => Card(
        margin: const EdgeInsets.only(bottom: 16),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (entry.image.isNotEmpty)
            Image.network(entry.image,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _buildImagePlaceholder()),
          Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.localizedTitle(_language),
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w600)),
                  if (showDate && entry.dateCreated != null)
                    Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(_formatDate(entry.dateCreated!),
                            style: TextStyle(color: Colors.grey.shade600))),
                  if (entry.localizedText(_language).isNotEmpty)
                    Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(_stripHtml(entry.localizedText(_language)),
                            style: const TextStyle(height: 1.5))),
                ],
              )),
        ]),
      );

  List<Widget> _contacts() {
    final p = _project;
    if ([
      p.contactName,
      p.contactPhone,
      p.contactEmail,
      p.contactAddress,
      p.contactUrl
    ].every((v) => v.isEmpty)) {
      return [_empty('project_contacts_empty')];
    }
    return [
      if (p.contactName.isNotEmpty)
        ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(p.contactName)),
      if (p.contactPhone.isNotEmpty)
        ListTile(
            leading: const Icon(Icons.phone_outlined),
            title: Text(p.contactPhone),
            onTap: () =>
                _openContact(Uri(scheme: 'tel', path: p.contactPhone))),
      if (p.contactEmail.isNotEmpty)
        ListTile(
            leading: const Icon(Icons.email_outlined),
            title: Text(p.contactEmail),
            onTap: () =>
                _openContact(Uri(scheme: 'mailto', path: p.contactEmail))),
      if (p.contactAddress.isNotEmpty)
        ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: Text(p.contactAddress)),
      if (p.contactUrl.isNotEmpty)
        ListTile(
            leading: const Icon(Icons.language),
            title: Text(p.contactUrl),
            onTap: () {
              final uri = Uri.tryParse(p.contactUrl);
              if (uri != null && ['http', 'https'].contains(uri.scheme)) {
                _openContact(uri);
              }
            }),
    ];
  }

  Future<void> _openContact(Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      /* Show the same retry message for unsupported contact apps. */
    }
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr('error'))));
    }
  }

  Widget _buildImagePlaceholder() {
    return Container(
      height: 220,
      color: AppColors.primary.withValues(alpha: 0.1),
      child: Center(
        child: Icon(Icons.image_outlined, color: AppColors.primary, size: 40),
      ),
    );
  }

  Widget _buildInterestedButton() {
    if (_isLoading) {
      return Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: _isToggling
          ? null
          : () {
              HapticFeedback.mediumImpact();
              _toggleInterest();
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: _isInterested ? Colors.grey.shade100 : AppColors.primary,
          borderRadius: BorderRadius.circular(14),
          border:
              _isInterested ? Border.all(color: Colors.grey.shade300) : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_isToggling)
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _isInterested ? Colors.grey.shade600 : Colors.white,
                  ),
                ),
              )
            else
              Icon(
                _isInterested ? Icons.check_circle_rounded : Icons.star_rounded,
                color: _isInterested ? Colors.grey.shade600 : Colors.white,
                size: 20,
              ),
            const SizedBox(width: 8),
            Text(
              _isInterested
                  ? context.tr('not_interested')
                  : context.tr('i_am_interested'),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: _isInterested ? Colors.grey.shade600 : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
