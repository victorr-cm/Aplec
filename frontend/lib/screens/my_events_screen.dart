import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../gen_l10n/app_localizations.dart';
import '../models/owned_event_model.dart';
import '../services/private_event_service.dart';
import '../utils/constants.dart';
import '../utils/media_url.dart';
import '../utils/owned_event_labels.dart';
import 'create_private_event_screen.dart';
import 'private_event_hub_screen.dart';

class MyEventsScreen extends StatefulWidget {
  final PrivateEventService service;

  // ignore: use_super_parameters
  MyEventsScreen({Key? key, PrivateEventService? service})
    : service = service ?? PrivateEventService(),
      super(key: key);

  @override
  State<MyEventsScreen> createState() => _MyEventsScreenState();
}

class _MyEventsScreenState extends State<MyEventsScreen> {
  bool _isLoading = true;
  String? _error;
  List<OwnedEventModel> _events = const [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final rawItems = await widget.service.getMyEvents();
      final events = rawItems.map(OwnedEventModel.fromMisEventosJson).toList();

      if (!mounted) return;
      setState(() {
        _events = events;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openHub(OwnedEventModel event) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            PrivateEventHubScreen(event: event, service: widget.service),
      ),
    );
    if (!mounted) return;
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.elsmeusEsdeveniments),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => CreatePrivateEventScreen()));
          if (!mounted) return;
          await _loadData();
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          AppLocalizations.of(context)!.crearEsdevenimentPrivat,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: RefreshIndicator(onRefresh: _loadData, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return ListView(
        children: [
          const SizedBox(height: 80),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(_error!),
            ),
          ),
        ],
      );
    }

    if (_events.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 80),
          Center(child: Text(AppLocalizations.of(context)!.encaraNoHasCriat)),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _events.length,
      separatorBuilder: (_, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        return _OwnedEventCard(
          event: _events[index],
          onTap: () => _openHub(_events[index]),
        );
      },
    );
  }
}

class _OwnedEventCard extends StatelessWidget {
  final OwnedEventModel event;
  final VoidCallback onTap;

  const _OwnedEventCard({required this.event, required this.onTap});

  Widget _imageFallback() {
    return Container(
      color: Colors.grey.shade200,
      child: Icon(Icons.event_rounded, size: 36, color: Colors.grey.shade400),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final imageUrl = resolveMediaUrl(event.imagenUrl);
    final hasImage = imageUrl.isNotEmpty;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                ),
                child: SizedBox(
                  width: 90,
                  height: 110,
                  child: hasImage
                      ? CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          errorWidget: (_, url, error) => _imageFallback(),
                        )
                      : _imageFallback(),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              event.title,
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.grey.shade400,
                            size: 22,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _smallChip(
                            event.isPrivate ? l10n.privat : l10n.publicLabel,
                            event.isPrivate
                                ? AppColors.primary.withValues(alpha: 0.12)
                                : Colors.grey.shade200,
                          ),
                          if (event.categoriaNombre != null)
                            _smallChip(
                              event.categoriaNombre!,
                              Colors.grey.shade100,
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatOwnedEventStartLabel(event),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      Text(
                        '${l10n.maxParticipantsColon} ${event.maxParticipantes}',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                      if (event.ciudad != null && event.ciudad!.isNotEmpty)
                        Text(
                          event.ciudad!,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _smallChip(String label, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Outfit',
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
