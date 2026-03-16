from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ("users", "0001_initial"),
        ("events", "0001_initial"),
    ]

    operations = [
        migrations.AddField(
            model_name="user",
            name="preferred_categories",
            field=models.ManyToManyField(
                blank=True,
                related_name="users",
                to="events.categoria",
            ),
        ),
    ]
