import django.utils.timezone
from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ("events", "0002_eventousuario_solicitudacceso"),
    ]

    operations = [
        migrations.AlterField(
            model_name="eventousuario",
            name="evento",
            field=models.OneToOneField(
                on_delete=models.deletion.CASCADE,
                related_name="evento_usuario",
                to="events.evento",
            ),
        ),
        migrations.AddField(
            model_name="eventousuario",
            name="created_at",
            field=models.DateTimeField(
                auto_now_add=True,
                default=django.utils.timezone.now,
            ),
            preserve_default=False,
        ),
        migrations.AddField(
            model_name="eventousuario",
            name="updated_at",
            field=models.DateTimeField(auto_now=True),
        ),
    ]
