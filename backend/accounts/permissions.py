from rest_framework.permissions import BasePermission

from .models import User


class IsAdmin(BasePermission):
    def has_permission(
        self,
        request,
        view,
    ):
        return (
            request.user.is_authenticated
            and request.user.role
            == User.Role.ADMIN
        )


class IsOSAS(BasePermission):
    def has_permission(
        self,
        request,
        view,
    ):
        return (
            request.user.is_authenticated
            and request.user.role
            == User.Role.OSAS
        )


class IsOSASOrAdmin(BasePermission):
    def has_permission(
        self,
        request,
        view,
    ):
        return (
            request.user.is_authenticated
            and request.user.role in [
                User.Role.OSAS,
                User.Role.ADMIN,
            ]
        )


class IsDepartmentHead(BasePermission):
    def has_permission(
        self,
        request,
        view,
    ):
        return (
            request.user.is_authenticated
            and request.user.role
            == User.Role.DEPT_HEAD
        )


class IsInstructor(BasePermission):
    def has_permission(
        self,
        request,
        view,
    ):
        return (
            request.user.is_authenticated
            and request.user.role
            == User.Role.INSTRUCTOR
        )


class IsStudent(BasePermission):
    def has_permission(
        self,
        request,
        view,
    ):
        return (
            request.user.is_authenticated
            and request.user.role
            == User.Role.STUDENT
        )


class IsApplicant(BasePermission):
    def has_permission(
        self,
        request,
        view,
    ):
        return (
            request.user.is_authenticated
            and request.user.role
            == User.Role.APPLICANT
        )