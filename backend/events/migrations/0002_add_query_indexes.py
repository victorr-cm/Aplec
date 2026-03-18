from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ("events", "0001_initial"),
    ]

    operations = [
        migrations.AddIndex(
            model_name="evento",
            index=models.Index(fields=["fecha_inicio"], name="events_evento_fecha_inicio_idx"),
        ),
        migrations.AddIndex(
            model_name="ubicacion",
            index=models.Index(fields=["ciudad"], name="events_ubicacion_ciudad_idx"),
        ),
        migrations.AddIndex(
            model_name="ubicacion",
            index=models.Index(fields=["comarca"], name="events_ubicacion_comarca_idx"),
        ),
    ]
