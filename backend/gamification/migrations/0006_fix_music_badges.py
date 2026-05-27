from django.db import migrations

def fix_music_badges(apps, schema_editor):
    Badge = apps.get_model('gamification', 'Badge')
    
    # 1. Reset incorrect icons on existing badges PK 2 and 3
    Badge.objects.filter(pk=2).update(icon_url=None, icon_locked_url=None)
    Badge.objects.filter(pk=3).update(icon_url=None, icon_locked_url=None)
    
    # Also reset PK 1 if it wasn't the correct InsigneaMusicaBronce badge
    Badge.objects.filter(pk=1).update(icon_url=None, icon_locked_url=None)

    # 2. Get or create the three new music badges correctly by name
    b1, _ = Badge.objects.get_or_create(
        name="InsigneaMusicaBronce",
        defaults={
            "description": "Assisteix a 1 esdeveniment de música.",
            "category": "musica",
            "level": "bronce",
            "required_events": 1,
            "is_special": False
        }
    )
    b1.icon_url = "assets/insignas/InsigneaMusicaBronce.jpeg"
    b1.icon_locked_url = "assets/insignas/InsigneaMusicaBronce.jpeg"
    b1.save()

    b2, _ = Badge.objects.get_or_create(
        name="InsigneaMusicaPlata",
        defaults={
            "description": "Assisteix a 5 esdeveniments de música.",
            "category": "musica",
            "level": "plata",
            "required_events": 5,
            "is_special": False
        }
    )
    b2.icon_url = "assets/insignas/InsigneaMusicaPlata.jpeg"
    b2.icon_locked_url = "assets/insignas/InsigneaMusicaPlata.jpeg"
    b2.save()

    b3, _ = Badge.objects.get_or_create(
        name="InsigneaMusicaOro",
        defaults={
            "description": "Assisteix a 10 esdeveniments de música.",
            "category": "musica",
            "level": "oro",
            "required_events": 10,
            "is_special": False
        }
    )
    b3.icon_url = "assets/insignas/InsigneaMusicaOro.jpeg"
    b3.icon_locked_url = "assets/insignas/InsigneaMusicaOro.jpeg"
    b3.save()

def reverse_fix(apps, schema_editor):
    Badge = apps.get_model('gamification', 'Badge')
    Badge.objects.filter(name__in=["InsigneaMusicaBronce", "InsigneaMusicaPlata", "InsigneaMusicaOro"]).delete()

class Migration(migrations.Migration):
    dependencies = [
        ('gamification', '0005_update_music_badges_assets'),
    ]
    operations = [
        migrations.RunPython(fix_music_badges, reverse_fix),
    ]
