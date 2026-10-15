from django.db import migrations, models


class Migration(migrations.Migration):

    dependencies = [
        (
            'exams',
            '0014_admissionintake_admissionexam_intake',
        ),
    ]

    operations = [
        migrations.AddField(
            model_name='admissionexamschedule',
            name='booking_deadline',
            field=models.DateTimeField(
                blank=True,
                null=True,
            ),
        ),
    ]