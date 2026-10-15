from django.db import migrations, models


class Migration(migrations.Migration):
    dependencies = [
        ('accounts', '0013_applicant_profile'),
    ]

    operations = [
        migrations.AddField(
            model_name='user',
            name='recovery_email',
            field=models.EmailField(blank=True, default='', max_length=254),
        ),
    ]
