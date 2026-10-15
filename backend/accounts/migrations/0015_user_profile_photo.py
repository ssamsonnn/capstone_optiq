import accounts.models
from django.db import migrations, models


class Migration(migrations.Migration):
    dependencies = [
        ('accounts', '0014_user_recovery_email'),
    ]

    operations = [
        migrations.AddField(
            model_name='user',
            name='profile_photo',
            field=models.ImageField(
                blank=True,
                default='',
                storage=accounts.models.profile_photo_storage,
                upload_to=accounts.models.profile_photo_upload_to,
            ),
        ),
    ]
