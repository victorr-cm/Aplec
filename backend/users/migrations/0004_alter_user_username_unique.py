from django.db import migrations, models


def blank_to_null(apps, schema_editor):
    user_model = apps.get_model("users", "User")
    user_model.objects.filter(username="").update(username=None)


class Migration(migrations.Migration):

    dependencies = [
        ("users", "0003_alter_user_avatar"),
    ]

    operations = [
        migrations.AlterField(
            model_name="user",
            name="username",
            field=models.CharField(
                blank=True,
                max_length=20,
                null=True,
                unique=True,
            ),
        ),
        migrations.RunPython(blank_to_null, migrations.RunPython.noop),
    ]
