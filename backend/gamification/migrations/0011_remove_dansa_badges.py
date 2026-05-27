from django.db import migrations


def remove_dansa_badges(apps, schema_editor):
    Badge = apps.get_model('gamification', 'Badge')
    Badge.objects.filter(name__in=[
        "InsigneaDansaBronce",
        "InsigneaDansaPlata",
        "InsigneaDansaOro",
    ]).delete()
    Badge.objects.filter(category='dansa', name='Crític de Dansa').delete()


class Migration(migrations.Migration):
    dependencies = [
        ('gamification', '0010_add_dansa_badges'),
    ]

    operations = [
        migrations.RunPython(remove_dansa_badges),
    ]
