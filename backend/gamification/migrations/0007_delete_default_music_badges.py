from django.db import migrations

def delete_default_music_badges(apps, schema_editor):
    Badge = apps.get_model('gamification', 'Badge')
    # Delete all default music badges (whose names start with 'Melòman')
    Badge.objects.filter(category='musica', name__startswith='Melòman').delete()

class Migration(migrations.Migration):
    dependencies = [
        ('gamification', '0006_fix_music_badges'),
    ]
    operations = [
        migrations.RunPython(delete_default_music_badges),
    ]
