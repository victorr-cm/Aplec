import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../models/event_model.dart';
import '../utils/constants.dart';
import '../services/event_service.dart';

class EventDetailScreen extends StatefulWidget {
  final EventModel event;
  final bool isPrivate;

  const EventDetailScreen({
    super.key,
    required this.event,
    this.isPrivate = false,
  });

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late EventService _eventService;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _eventService = EventService();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                widget.event.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  shadows: [Shadow(color: Colors.black, blurRadius: 10)],
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: widget.event.imageUrl.isNotEmpty
                        ? widget.event.imageUrl
                        : 'https://via.placeholder.com/400x300',
                    fit: BoxFit.cover,
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black54],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverList(
            delegate: SliverChildListDelegate([
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.event.subtitle != null &&
                        widget.event.subtitle!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 15),
                        child: Text(
                          widget.event.subtitle!,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.black54,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    _buildInfoRow(
                      Icons.calendar_today,
                      'Fecha inicio',
                      widget.event.date,
                    ),
                    if (widget.event.endDate != null &&
                        widget.event.endDate!.isNotEmpty) ...[
                      const SizedBox(height: 15),
                      _buildInfoRow(
                        Icons.event,
                        'Fecha fin',
                        widget.event.endDate!,
                      ),
                    ],
                    if (widget.event.schedule != null &&
                        widget.event.schedule!.isNotEmpty) ...[
                      const SizedBox(height: 15),
                      _buildInfoRow(
                        Icons.access_time,
                        'Horario',
                        widget.event.schedule!,
                      ),
                    ],
                    const SizedBox(height: 15),
                    _buildInfoRow(
                      Icons.location_on,
                      'Ubicación',
                      [
                        if (widget.event.address != null &&
                            widget.event.address!.isNotEmpty)
                          widget.event.address!,
                        widget.event.location,
                      ].join(', '),
                    ),
                    const SizedBox(height: 15),
                    _buildInfoRow(
                      Icons.category,
                      'Categoría',
                      widget.event.category,
                    ),
                    const SizedBox(height: 15),
                    _buildInfoRow(
                      Icons.euro,
                      'Precio',
                      widget.event.isFree
                          ? 'Gratuito'
                          : widget.event.price > 0
                          ? '${widget.event.price}€'
                          : 'Gratuito',
                    ),
                    if (widget.event.urlWeb != null &&
                        widget.event.urlWeb!.isNotEmpty) ...[
                      const SizedBox(height: 15),
                      _buildInfoRow(
                        Icons.language,
                        'Web',
                        widget.event.urlWeb!,
                      ),
                    ],
                    if (widget.event.description != null &&
                        widget.event.description!.isNotEmpty) ...[
                      const SizedBox(height: 25),
                      const Text(
                        'Información del Evento',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Outfit',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        widget.event.description!,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _handleButtonPress,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : Text(
                                widget.isPrivate
                                    ? 'Solicitar unirse'
                                    : (widget.event.ticketButtonLabel != null &&
                                              widget
                                                  .event
                                                  .ticketButtonLabel!
                                                  .isNotEmpty
                                          ? widget.event.ticketButtonLabel!
                                          : 'Reservar / Entradas'),
                                style: const TextStyle(color: Colors.white),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  Future<void> _handleButtonPress() async {
    if (!widget.isPrivate) {
      // Para eventos públicos, simplemente mostrar un mensaje
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Funcionalidad próximamente')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final eventId = int.parse(widget.event.id);
      final result = await _eventService.requestAccess(eventId);

      if (mounted) {
        if (result['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Solicitud enviada correctamente'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Error: ${result['message'] ?? 'Error desconocido'}',
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 24),
        const SizedBox(width: 15),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
      ],
    );
  }
}
