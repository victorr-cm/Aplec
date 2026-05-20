import '../models/owned_event_model.dart';

String formatOwnedEventDate(DateTime? date) {
  if (date == null) return '-';
  final d = date.day.toString().padLeft(2, '0');
  final m = date.month.toString().padLeft(2, '0');
  final y = date.year.toString();
  return '$d/$m/$y';
}

bool isVirtualModality(String? modalidad) {
  final normalized = (modalidad ?? '').toLowerCase();
  return normalized.contains('virtual') ||
      normalized.contains('no presencial') ||
      normalized.contains('en linea') ||
      normalized.contains('en línia') ||
      normalized.contains('online') ||
      normalized.contains('digital');
}

bool hasWildcardOwnedEventDate(DateTime? fechaInicio, DateTime? fechaFin) {
  return (fechaInicio?.year == 9999) || (fechaFin?.year == 9999);
}

String formatOwnedEventStartLabel(OwnedEventModel event) {
  final hideDates =
      event.ocultarFechas ||
      event.esPermanente ||
      hasWildcardOwnedEventDate(event.fechaInicio, event.fechaFin);
  if (hideDates) {
    return isVirtualModality(event.modalidad)
        ? 'Actividad Virtual'
        : 'Permanent';
  }
  return formatOwnedEventDate(event.fechaInicio);
}
