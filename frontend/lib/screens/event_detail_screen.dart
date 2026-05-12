import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../models/event_model.dart';
import '../utils/constants.dart';
import '../services/event_service.dart';
import 'package:provider/provider.dart';
import '../providers/event_provider.dart';
import '../providers/chat_provider.dart';
import 'chat_screen.dart';
import 'package:url_launcher/url_launcher.dart';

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
  bool _isCalendarLoading = false;
  bool _isAttendLoading = false;
  EventModel? _detailedEvent;

  @override
  void initState() {
    super.initState();
    _eventService = EventService();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    final provider = Provider.of<EventProvider>(context, listen: false);
    final evt = await provider.getEventById(widget.event.id);
    if (mounted && evt != null) {
      setState(() {
        _detailedEvent = evt;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final eventToShow = _detailedEvent ?? widget.event;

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
                    errorWidget: (context, url, error) => Container(
                      color: Colors.grey[300],
                      child: const Center(
                        child: Icon(
                          Icons.image_not_supported,
                          size: 48,
                          color: Colors.grey,
                        ),
                      ),
                    ),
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
                    if (eventToShow.subtitle != null &&
                        eventToShow.subtitle!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 15),
                        child: Text(
                          eventToShow.subtitle!,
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
                      eventToShow.date,
                    ),

                    const SizedBox(height: 15),
                    _buildInfoRow(
                      Icons.location_on,
                      'Ubicación',
                      [
                        if (eventToShow.address != null &&
                            eventToShow.address!.isNotEmpty)
                          eventToShow.address!,
                        eventToShow.location,
                      ].join(', '),
                    ),
                    const SizedBox(height: 15),
                    _buildInfoRow(
                      Icons.category,
                      'Categoría',
                      eventToShow.category,
                    ),
                    const SizedBox(height: 15),
                    _buildInfoRow(
                      Icons.euro,
                      'Precio',
                      eventToShow.isFree
                          ? 'Gratuito'
                          : eventToShow.price > 0
                          ? '${eventToShow.price}€'
                          : 'Gratuito',
                    ),

                    if (eventToShow.description != null &&
                        eventToShow.description!.isNotEmpty) ...[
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
                        eventToShow.description!,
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
                                    : (eventToShow.ticketButtonLabel != null &&
                                              eventToShow
                                                  .ticketButtonLabel!
                                                  .isNotEmpty
                                          ? eventToShow.ticketButtonLabel!
                                          : 'Reservar / Entradas'),
                                style: const TextStyle(color: Colors.white),
                              ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isAttendLoading ? null : _handleAttendance,
                        icon: _isAttendLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Icon(
                                Icons.check_circle_outline_rounded,
                                color: Colors.white,
                              ),
                        label: const Text(
                          'Asistiré',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ChatScreen(
                                eventoId: int.parse(widget.event.id),
                                eventoTitulo: widget.event.title,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.chat_bubble_outline,
                          color: AppColors.primary,
                        ),
                        label: const Text(
                          'Chat del evento',
                          style: TextStyle(color: AppColors.primary),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          side: const BorderSide(color: AppColors.primary),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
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

  /// Registra la asistencia al evento y ofrece añadirlo a Google Calendar.
  Future<void> _handleAttendance() async {
    setState(() => _isAttendLoading = true);
    try {
      final eventId = int.parse(widget.event.id);
      final result = await _eventService.registerAttendance(eventId);

      if (!mounted) return;

      if (result['success'] == true) {
        final alreadyRegistered = result['already_registered'] == true;
        if (!alreadyRegistered) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('¡Asistencia registrada correctamente!'),
              backgroundColor: Colors.green,
            ),
          );
        }
        // Mostrar popup para Google Calendar
        await _showCalendarDialog();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${result['message'] ?? 'No se pudo registrar la asistencia'}',
            ),
            backgroundColor: Colors.red,
          ),
        );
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
        setState(() => _isAttendLoading = false);
      }
    }
  }

  /// Muestra el diálogo preguntando si guardar en Google Calendar.
  Future<void> _showCalendarDialog() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              Icons.calendar_month_rounded,
              color: AppColors.primary,
              size: 28,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                '¿Guardar en Google Calendar?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: const Text(
          '¿Quieres que te añadamos este evento en tu Google Calendar para que no te lo pierdas?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('No, gracias'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text(
              'Sí, añadir',
              style: TextStyle(color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await _addToCalendar();
    }
  }

  Future<void> _addToCalendar() async {
    setState(() => _isCalendarLoading = true);
    try {
      final eventId = int.parse(widget.event.id);
      final result = await _eventService.addToGoogleCalendar(eventId);

      if (!mounted) return;

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Añadido al calendario'),
            backgroundColor: Colors.green,
          ),
        );
        final link = result['calendar_link'];
        if (link != null && link.isNotEmpty) {
          final uri = Uri.tryParse(link);
          if (uri != null && await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        }
      } else if (result['needs_auth'] == true) {
        final authUrl = result['auth_url'];
        if (authUrl != null && authUrl.isNotEmpty) {
          final uri = Uri.tryParse(authUrl);
          if (uri != null && await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('No se pudo abrir la página de autenticación'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${result['message'] ?? 'Error desconocido'}'),
            backgroundColor: Colors.red,
          ),
        );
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
        setState(() => _isCalendarLoading = false);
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
