from django.urls import path

from .views import MySkillTestsView, StartSkillTestView, SubmitSkillTestView

urlpatterns = [
    path("", MySkillTestsView.as_view(), name="skill-tests"),
    path("start/", StartSkillTestView.as_view(), name="skill-test-start"),
    path("<int:pk>/submit/", SubmitSkillTestView.as_view(), name="skill-test-submit"),
]
