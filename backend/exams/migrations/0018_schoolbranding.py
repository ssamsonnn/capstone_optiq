from django.conf import settings
from django.db import migrations, models
import django.db.models.deletion


class Migration(migrations.Migration):

    dependencies = [
        ('exams', '0017_admissionprogrammaster_and_more'),
        migrations.swappable_dependency(settings.AUTH_USER_MODEL),
    ]

    operations = [
        migrations.CreateModel(
            name='SchoolBranding',
            fields=[
                ('id', models.BigAutoField(auto_created=True, primary_key=True, serialize=False, verbose_name='ID')),
                ('school_name', models.CharField(default='MANUEL S. ENVERGA UNIVERSITY FOUNDATION', max_length=200)),
                ('campus_name', models.CharField(blank=True, default='Lucena City', max_length=200)),
                ('academic_year', models.CharField(blank=True, default='', max_length=80)),
                ('accent_color', models.CharField(default='#7A0019', help_text='Hex color in #RRGGBB format.', max_length=7)),
                ('footer_text', models.CharField(blank=True, default='EvalSmart OMR-Based Examination System', max_length=200)),
                ('logo', models.ImageField(blank=True, null=True, upload_to='school_branding/')),
                ('updated_at', models.DateTimeField(auto_now=True)),
                ('updated_by', models.ForeignKey(blank=True, null=True, on_delete=django.db.models.deletion.SET_NULL, related_name='school_branding_updates', to=settings.AUTH_USER_MODEL)),
            ],
            options={
                'verbose_name': 'School Branding',
                'verbose_name_plural': 'School Branding',
            },
        ),
    ]
