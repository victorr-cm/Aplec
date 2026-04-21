import 'package:flutter/material.dart';
import 'comarca_model.dart';
import 'catalonia_map_widget.dart';

// ── Comarca color palette ─────────────────────────────────────────────────
const _colors = [
  Color(0xFFE63946), // red
  Color(0xFFE76F51), // orange-red
  Color(0xFFF4A261), // orange
  Color(0xFFE9C46A), // golden
  Color(0xFF2A9D8F), // teal
  Color(0xFF57B8A8), // light teal
  Color(0xFF4895EF), // blue
  Color(0xFF4361EE), // indigo
  Color(0xFF7B2D8B), // purple
  Color(0xFFC77DFF), // lavender
  Color(0xFF06D6A0), // mint
  Color(0xFF8AC926), // lime
  Color(0xFFFFBE0B), // amber
  Color(0xFFFF6B6B), // coral
  Color(0xFF48CAE4), // sky
  Color(0xFF0077B6), // deep blue
  Color(0xFF6A4C93), // violet
  Color(0xFFFF9F1C), // bright orange
  Color(0xFF2EC4B6), // turquoise
  Color(0xFFCB4335), // brick
  Color(0xFF1B998B), // sea green
  Color(0xFFFF595E), // salmon
  Color(0xFF6EEB83), // green
  Color(0xFF3D405B), // dark blue-gray
  Color(0xFFB5838D), // rose
  Color(0xFFE07A5F), // terracotta
  Color(0xFF3D9970), // olive green
  Color(0xFFF7B731), // sunflower
  Color(0xFF45B7D1), // cerulean
  Color(0xFFFF85A1), // pink
  Color(0xFF9B59B6), // amethyst
  Color(0xFF1ABC9C), // emerald
  Color(0xFFE74C3C), // crimson
];

// ── SVG path ID → Comarca name mapping ──────────────────────────────────────
// IDs come directly from the Wikimedia "Mapa_comarcal_de_Catalunya.svg".
// Order follows geographic position (N→S, W→E).
final _comarcaData = [
  ('path8', "Val d'Aran"),
  ('path12', 'Alta Ribagorça'),
  ('path18', 'Pallars Sobirà'),
  ('path50', 'Pallars Jussà'),
  ('path24', 'Cerdanya'),
  ('path30', 'Ripollès'),
  ('path238', 'Osona'),
  ('path40', 'Alt Empordà'),
  ('path74', 'Berguedà'),
  ('path42', 'Garrotxa'),
  ('path62', 'Solsonès'),
  ('path76', 'Baix Empordà'),
  ('path80', 'Segarra'),
  ('path84', 'La Selva'),
  ('path90', 'Gironès'),
  ('path100', "Pla de l'Estany"),
  ('path104', 'Alt Urgell'),
  ('path120', 'Segrià'),
  ('path106', 'Anoia'),
  ('path122', 'Vallès Oriental'),
  ('path116', 'Vallès Occidental'),
  ('path136', 'Urgell'),
  ('path140', 'Alt Penedès'),
  ('path138', 'Barcelonès'),
  ('path982', 'Garrigues'),
  ('path1014', 'Maresme'),
  ('path1242', 'Conca de Barberà'),
  ('path1202', 'Garraf'),
  ('path1210', 'Priorat'),
  ('path144', 'Alt Camp'),
  ('path152', 'Tarragonès'),
  ('path156', 'Baix Camp'),
  ('path166', 'Ribera d\'Ebre'),
];

List<Comarca> _buildComarcas() {
  return List.generate(_comarcaData.length, (i) {
    final (id, name) = _comarcaData[i];
    return Comarca(id: id, name: name, color: _colors[i % _colors.length]);
  });
}

// ─────────────────────────────────────────────────────────────────────────────

class AlbumScreen extends StatefulWidget {
  const AlbumScreen({Key? key}) : super(key: key);

  @override
  State<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends State<AlbumScreen> {
  late List<Comarca> _comarcas = _buildComarcas();

  void _onTap(Comarca comarca) {
    if (comarca.isUnlocked) {
      _showUnlockedDialog(comarca);
    } else {
      _showLockedSnack(comarca);
    }
  }

  void _showLockedSnack(Comarca c) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            const Icon(Icons.lock_rounded, color: Colors.white60, size: 20),
            const SizedBox(width: 10),
            Text(
              '${c.name} encara no s\'ha desbloquejat',
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showUnlockedDialog(Comarca c) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E2A3A),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: c.color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              c.name,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Text(
          'Obre l\'àlbum cultural de ${c.name}?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel·la',
              style: TextStyle(color: Colors.white38),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: c.color,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(context);
              // TODO: navega a l'àlbum de la comarca
            },
            child: const Text('Obre'),
          ),
        ],
      ),
    );
  }

  // TEST: unlock / lock a comarca for demo
  void _toggleDemo(int index) {
    setState(() {
      final c = _comarcas[index];
      _comarcas[index] = c.copyWith(isUnlocked: !c.isUnlocked);
    });
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = _comarcas.where((c) => c.isUnlocked).length;
    final total = _comarcas.length;

    return Scaffold(
      backgroundColor: const Color(0xFF0D1B2E),
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Àlbum Cultural',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.5,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Descobreix Catalunya comarca a comarca',
                        style: TextStyle(color: Colors.white54, fontSize: 13),
                      ),
                    ],
                  ),
                  const Spacer(),
                  // progress pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E2A3A),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '$unlocked / $total',
                      style: const TextStyle(
                        color: Color(0xFFD4A017),
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Progress bar ─────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: total > 0 ? unlocked / total : 0,
                  minHeight: 6,
                  backgroundColor: const Color(0xFF1E2A3A),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFFD4A017),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ── Map ──────────────────────────────────────────────────────────
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF152236),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: CataloniaMapWidget(
                      comarcas: _comarcas,
                      onComarcaTap: _onTap,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // ── Comarca list (horizontal chips) ──────────────────────────────
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _comarcas.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final c = _comarcas[i];
                  return GestureDetector(
                    onTap: () => _toggleDemo(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: c.isUnlocked
                            ? c.color.withOpacity(0.2)
                            : const Color(0xFF1E2A3A),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: c.isUnlocked ? c.color : Colors.white12,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (c.isUnlocked)
                            Container(
                              width: 8,
                              height: 8,
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: c.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                          if (!c.isUnlocked)
                            const Icon(
                              Icons.lock_rounded,
                              size: 12,
                              color: Colors.white30,
                            ),
                          const SizedBox(width: 4),
                          Text(
                            c.name,
                            style: TextStyle(
                              fontSize: 12,
                              color: c.isUnlocked ? c.color : Colors.white38,
                              fontWeight: c.isUnlocked
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }
}
