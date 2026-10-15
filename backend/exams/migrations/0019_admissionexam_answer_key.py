from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        ('exams', '0018_schoolbranding'),
    ]

    operations = [
        migrations.AddField(
            model_name='admissionexam',
            name='answer_key',
            field=models.JSONField(blank=True, default=dict),
        ),
        migrations.AddField(
            model_name='admissionexam',
            name='answer_key_source_name',
            field=models.CharField(blank=True, max_length=255),
        ),
        migrations.AddField(
            model_name='admissionexam',
            name='answer_key_updated_at',
            field=models.DateTimeField(blank=True, null=True),
        ),
    ]
