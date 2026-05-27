from django.db import migrations

def add_theater_badges(apps, schema_editor):
    Badge = apps.get_model('gamification', 'Badge')
    
    # 1. Delete default theater badge 'Crític de Teatre'
    Badge.objects.filter(category='teatre', name='Crític de Teatre').delete()
    
    # 2. Insert the three new custom theater badges
    b1, _ = Badge.objects.get_or_create(
        name="InsigneaTeatreBronce",
        defaults={
            "description": "Assisteix a 1 esdeveniment de teatre.",
            "category": "teatre",
            "level": "bronce",
            "required_events": 1,
            "is_special": False
        }
    )
    b1.icon_url = "assets/insignas/InsigneaTeatreBronce.jpeg"
    b1.icon_locked_url = "assets/insignas/InsigneaTeatreBronce.jpeg"
    b1.save()

    b2, _ = Badge.objects.get_or_create(
        name="InsigneaTeatrePlata",
        defaults={
            "description": "Assisteix a 5 esdeveniments de teatre.",
            "category": "teatre",
            "level": "plata",
            "required_events": 5,
            "is_special": False
        }
    )
    b2.icon_url = "assets/insignas/InsigneaTeatrePlata.jpeg"
    b2.icon_locked_url = "assets/insignas/InsigneaTeatrePlata.jpeg"
    b2.save()

    b3, _ = Badge.objects.get_or_create(
        name="InsigneaTeatreOro",
        defaults={
            "description": "Assisteix a 10 esdeveniments de teatre.",
            "category": "teatre",
            "level": "oro",
            "required_events": 10,
            "is_special": False
        }
    )
    b3.icon_url = "assets/insignas/InsigneaTeatreOro.jpeg"
    b3.icon_locked_url = "assets/insignas/InsigneaTeatreOro.jpeg"
    b3.save()

def reverse_theater_badges(apps, schema_editor):
    Badge = apps.get_model('gamification', 'Badge')
    Badge.objects.filter(name__in=["InsigneaTeatreBronce", "InsigneaTeatrePlata", "InsigneaTeatreOro"]).delete()

class Migration(migrations.Migration):
    dependencies = [
        ('gamification', '0007_delete_default_music_badges'),
    ]
    operations = [
        migrations.RunPython(add_theater_badges, reverse_theater_badges),
    ]
