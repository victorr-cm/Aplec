from django.db import migrations

def update_music_badges(apps, schema_editor):
    Badge = apps.get_model('gamification', 'Badge')
    
    # Melòman de Bronze
    Badge.objects.filter(pk=1).update(
        icon_url="assets/insignas/InsigneaMusicaBronce.jpeg",
        icon_locked_url="assets/insignas/InsigneaMusicaBronce.jpeg"
    )
    # Melòman de Plata
    Badge.objects.filter(pk=2).update(
        icon_url="assets/insignas/InsigneaMusicaPlata.jpeg",
        icon_locked_url="assets/insignas/InsigneaMusicaPlata.jpeg"
    )
    # Melòman d'Or
    Badge.objects.filter(pk=3).update(
        icon_url="assets/insignas/InsigneaMusicaOro.jpeg",
        icon_locked_url="assets/insignas/InsigneaMusicaOro.jpeg"
    )

def reverse_update_music_badges(apps, schema_editor):
    Badge = apps.get_model('gamification', 'Badge')
    Badge.objects.filter(pk__in=[1, 2, 3]).update(icon_url=None, icon_locked_url=None)

class Migration(migrations.Migration):
    dependencies = [
        ('gamification', '0004_alter_badge_condition_type'),
    ]
    operations = [
        migrations.RunPython(update_music_badges, reverse_update_music_badges),
    ]
