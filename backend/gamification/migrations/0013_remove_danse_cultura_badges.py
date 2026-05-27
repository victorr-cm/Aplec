from django.db import migrations


def remove_danse_and_cultura_badges(apps, schema_editor):
    Badge = apps.get_model('gamification', 'Badge')

    # Delete badges whose category is 'cultura' (case-insensitive)
    Badge.objects.filter(category__iexact='cultura').delete()

    # Delete badges whose category is 'danse' (case-insensitive)
    Badge.objects.filter(category__iexact='danse').delete()

    # Also remove any common cultural badge names (legacy fixtures)
    Badge.objects.filter(name__in=[
        'Culte de Bronze',
        'Culte de Plata',
        "Culte d'Or",
    ]).delete()


class Migration(migrations.Migration):
    dependencies = [
        ('gamification', '0012_add_cine_dansa_museu_badges'),
    ]

    operations = [
        migrations.RunPython(remove_danse_and_cultura_badges, migrations.RunPython.noop),
    ]
