from pydantic import BaseModel, EmailStr
from typing import Optional


class UserSignUp(BaseModel):
    email: EmailStr
    password: str
    #full_name: str
    role: str  # Example: "Student/Faculty", "Parent", etc.

class UserProfile(BaseModel):
    email: EmailStr
    full_name: str
    address: Optional[str] = None
    department: Optional[str] = None
    role: str  # "Student" or "Faculty"
    profile_image: Optional[str] = None
    extra_field: Optional[str] = None  # "Class" for students, "Charge in GA" for faculty

