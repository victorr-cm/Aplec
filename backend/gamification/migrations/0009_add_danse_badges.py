from django.db import migrations

def add_danse_badges(apps, schema_editor):
    Badge = apps.get_model('gamification', 'Badge')
    
    # 1. Delete default theater badge 'Crític de danse'
    Badge.objects.filter(category='dansa', name='Crític de Dansa').delete()
    
    # 2. Insert the three new custom theater badges
    b1, _ = Badge.objects.get_or_create(
        name="InsigneaDansaBronce",
        defaults={
            "description": "Assisteix a 1 esdeveniment de dansa.",
            "category": "dansa",
            "level": "bronce",
            "required_events": 1,
            "is_special": False
        }
    )
    b1.icon_url = "assets/insignas/InsigneaDansaBronce.png"
    b1.icon_locked_url = "assets/insignas/InsigneaDansaBronce.png"
    b1.save()

    b2, _ = Badge.objects.get_or_create(
        name="InsigneaDansaPlata",
        defaults={
            "description": "Assisteix a 5 esdeveniments de dansa.",
            "category": "dansa",
            "level": "plata",
            "required_events": 5,
            "is_special": False
        }
    )
    b2.icon_url = "assets/insignas/InsigneaDansaPlata.png"
    b2.icon_locked_url = "assets/insignas/InsigneaDansaPlata.png"
    b2.save()

    b3, _ = Badge.objects.get_or_create(
        name="InsigneaDansaOro",
        defaults={
            "description": "Assisteix a 10 esdeveniments de dansa.",
            "category": "dansa",
            "level": "oro",
            "required_events": 10,
            "is_special": False
        }
    )
    b3.icon_url = "assets/insignas/InsigneaDansaOro.png"
    b3.icon_locked_url = "assets/insignas/InsigneaDansaOro.png"
    b3.save()

def reverse_danse_badges(apps, schema_editor):
    Badge = apps.get_model('gamification', 'Badge')
    Badge.objects.filter(name__in=["InsigneaDansaBronce", "InsigneaDansaPlata", "InsigneaDansaOro"]).delete()

class Migration(migrations.Migration):
    dependencies = [
        ('gamification', '0008_add_theater_badges'),
    ]
    operations = [
        migrations.RunPython(add_danse_badges, reverse_danse_badges),
    ]
