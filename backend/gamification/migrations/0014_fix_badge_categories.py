from django.db import migrations


def fix_badge_categories(apps, schema_editor):
    Badge = apps.get_model("gamification", "Badge")
    # "cine" -> "cinema"  (Categoria en BD es "Cinema", normaliza a "cinema")
    Badge.objects.filter(category="cine").update(category="cinema")
    # "Museu" -> "museus i patrimoni"  (Categoria en BD es "Museus i patrimoni")
    Badge.objects.filter(category="Museu").update(category="museus i patrimoni")


def reverse_fix(apps, schema_editor):
    Badge = apps.get_model("gamification", "Badge")
    Badge.objects.filter(category="cinema").update(category="cine")
    Badge.objects.filter(category="museus i patrimoni").update(category="Museu")


class Migration(migrations.Migration):
    dependencies = [
        ("gamification", "0013_remove_danse_cultura_badges"),
    ]

    operations = [
        migrations.RunPython(fix_badge_categories, reverse_fix),
    ]
