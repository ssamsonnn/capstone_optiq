from django.db import migrations, models


class Migration(migrations.Migration):
    dependencies = [
        ('exams', '0021_standardized_result_stanine'),
    ]

    operations = [
        migrations.AddField(
            model_name='admissionprogram',
            name='required_standardized_sections',
            field=models.JSONField(blank=True, default=list),
        ),
    ]
