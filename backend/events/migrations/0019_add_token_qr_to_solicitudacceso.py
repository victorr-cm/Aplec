# Generated manually for backend-private-events change

import uuid

from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ("events", "0018_add_imagen_to_evento"),
    ]

    operations = [
        migrations.AddField(
            model_name="solicitudacceso",
            name="token_qr",
            field=models.UUIDField(blank=True, db_index=True, null=True, unique=True),
        ),
        migrations.AddField(
            model_name="solicitudacceso",
            name="token_qr_usado",
            field=models.BooleanField(default=False),
        ),
    ]
