from django.db import migrations, models


class Migration(migrations.Migration):
    dependencies = [
        ('exams', '0020_seed_standardized_admission_sections'),
    ]

    operations = [
        migrations.AddField(
            model_name='admissionprogram',
            name='required_stanine',
            field=models.PositiveSmallIntegerField(
                blank=True,
                choices=[
                    (1, '1'),
                    (2, '2'),
                    (3, '3'),
                    (4, '4'),
                    (5, '5'),
                    (6, '6'),
                    (7, '7'),
                    (8, '8'),
                    (9, '9'),
                ],
                null=True,
            ),
        ),
        migrations.AddField(
            model_name='admissionresult',
            name='section_scores',
            field=models.JSONField(blank=True, default=list),
        ),
        migrations.AddField(
            model_name='admissionresult',
            name='stanine_average',
            field=models.DecimalField(
                blank=True,
                decimal_places=2,
                max_digits=4,
                null=True,
            ),
        ),
        migrations.AddField(
            model_name='admissionresult',
            name='overall_stanine',
            field=models.PositiveSmallIntegerField(
                blank=True,
                choices=[
                    (1, '1'),
                    (2, '2'),
                    (3, '3'),
                    (4, '4'),
                    (5, '5'),
                    (6, '6'),
                    (7, '7'),
                    (8, '8'),
                    (9, '9'),
                ],
                null=True,
            ),
        ),
    ]
