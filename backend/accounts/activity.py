from .models import ActivityLog


def get_user_display_name(user):
    if user is None:
        return ''

    first_name = (
        user.first_name or ''
    ).strip()

    last_name = (
        user.last_name or ''
    ).strip()

    full_name = (
        f'{first_name} {last_name}'
    ).strip()

    if full_name:
        return full_name

    if user.email:
        return user.email

    return user.username


def log_activity(
    *,
    actor,
    action_type,
    description,
    target_type='',
    target_id='',
    target_name='',
    metadata=None,
):
    """
    Save a persistent audit/activity record.

    Never pass passwords, JWTs, database credentials, or other secrets
    inside description/metadata.
    """

    actor_value = actor

    if (
        actor_value is not None
        and not getattr(
            actor_value,
            'is_authenticated',
            False
        )
    ):
        actor_value = None

    return ActivityLog.objects.create(
        actor=actor_value,
        action_type=action_type,
        target_type=target_type,
        target_id=(
            str(target_id)
            if target_id is not None
            else ''
        ),
        target_name=target_name or '',
        description=description,
        metadata=metadata or {},
    )
