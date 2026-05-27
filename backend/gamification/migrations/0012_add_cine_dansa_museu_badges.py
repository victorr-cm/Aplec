from django.db import migrations


def add_cine_dansa_museu_badges(apps, schema_editor):
    Badge = apps.get_model('gamification', 'Badge')

    badges = [
        {
            "name": "InsignaCineBronce",
            "description": "Assisteix a 1 esdeveniment de cine.",
            "category": "cine",
            "level": "bronce",
            "required_events": 1,
            "icon": "assets/insignas/InsigneaCineBronce.png",
        },
        {
            "name": "InsignaCinePlata",
            "description": "Assisteix a 5 esdeveniments de cine.",
            "category": "cine",
            "level": "plata",
            "required_events": 5,
            "icon": "assets/insignas/InsigneaCinePlata.png",
        },
        {
            "name": "InsignaCineOro",
            "description": "Assisteix a 10 esdeveniments de cine.",
            "category": "cine",
            "level": "oro",
            "required_events": 10,
            "icon": "assets/insignas/InsigneaCineOro.png",
        },
        {
            "name": "InsignaDansaBronce",
            "description": "Assisteix a 1 esdeveniment de dansa.",
            "category": "dansa",
            "level": "bronce",
            "required_events": 1,
            "icon": "assets/insignas/InsigneaDansaBronce.png",
        },
        {
            "name": "InsignaDansaPlata",
            "description": "Assisteix a 5 esdeveniments de dansa.",
            "category": "dansa",
            "level": "plata",
            "required_events": 5,
            "icon": "assets/insignas/InsigneaDansaPlata.png",
        },
        {
            "name": "InsignaDansaOro",
            "description": "Assisteix a 10 esdeveniments de dansa.",
            "category": "dansa",
            "level": "oro",
            "required_events": 10,
            "icon": "assets/insignas/InsigneaDansaOro.png",
        },
        {
            "name": "InsigneaMuseuBronce",
            "description": "Assisteix a 1 esdeveniment de museu.",
            "category": "Museu",
            "level": "bronce",
            "required_events": 1,
            "icon": "assets/insignas/InsigneaMuseuBronce.png",
        },
        {
            "name": "InsigneaMuseuPlata",
            "description": "Assisteix a 5 esdeveniments de museu.",
            "category": "Museu",
            "level": "plata",
            "required_events": 5,
            "icon": "assets/insignas/InsigneaMuseuPlata.png",
        },
        {
            "name": "InsigneaMuseuOro",
            "description": "Assisteix a 10 esdeveniments de museu.",
            "category": "Museu",
            "level": "oro",
            "required_events": 10,
            "icon": "assets/insignas/InsigneaMuseuOro.png",
        },
    ]

    for badge_data in badges:
        badge, _ = Badge.objects.get_or_create(
            name=badge_data["name"],
            defaults={
                "description": badge_data["description"],
                "category": badge_data["category"],
                "level": badge_data["level"],
                "required_events": badge_data["required_events"],
                "is_special": False,
            },
        )
        badge.icon_url = badge_data["icon"]
        badge.icon_locked_url = badge_data["icon"]
        badge.save()


def reverse_cine_dansa_museu_badges(apps, schema_editor):
    Badge = apps.get_model('gamification', 'Badge')
    Badge.objects.filter(name__in=[
        "InsignaCineBronce",
        "InsignaCinePlata",
        "InsignaCineOro",
        "InsignaDansaBronce",
        "InsignaDansaPlata",
        "InsignaDansaOro",
        "InsigneaMuseuBronce",
        "InsigneaMuseuPlata",
        "InsigneaMuseuOro",
    ]).delete()


class Migration(migrations.Migration):
    dependencies = [
        ("gamification", "0011_remove_dansa_badges"),
    ]

    operations = [
        migrations.RunPython(add_cine_dansa_museu_badges, reverse_cine_dansa_museu_badges),
    ]
