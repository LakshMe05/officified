from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, EmailStr, validator
from database import supabase
import logging
import re

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

router = APIRouter()

class UserSignUp(BaseModel):
    email: EmailStr
    password: str
    role: str  # Student, Parent, Teacher, Staff
    
    @validator('email')
    def validate_email(cls, v):
        # More strict email validation pattern
        pattern = r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'
        if not re.match(pattern, v):
            raise ValueError('Please provide a valid email address')
        return v
    
    @validator('password')
    def validate_password(cls, v):
        if len(v) < 6:
            raise ValueError('Password must be at least 6 characters long')
        return v
    
    @validator('role')
    def validate_role(cls, v):
        valid_roles = ['Student', 'Parent', 'Teacher', 'Staff']
        if v not in valid_roles:
            raise ValueError(f'Role must be one of: {", ".join(valid_roles)}')
        return v

class UserLogin(BaseModel):
    email: EmailStr
    password: str

@router.post("/signup")
async def signup_user(user_data: UserSignUp):
    try:
        email = user_data.email
        password = user_data.password
        role = user_data.role

        logger.info(f"Signup attempt: email={email}, role={role}")
        
        # **Step 1:** Register user in `auth.users` with email auto-confirm
        try:
            # Use admin functions to create user and auto-confirm email

            admin_auth_response = supabase.auth.admin.create_user({
                "email": email,
                "password": password,
                "email_confirm": True  # This is the key setting to auto-confirm email
            })
            logger.info(f"Admin Auth Response: {admin_auth_response}")
            if not admin_auth_response.user:
                logger.error("Signup failed: No user returned from Supabase.")
                raise HTTPException(status_code=400, detail="User creation failed")

            user_id = admin_auth_response.user.id  # Get the new user's ID
            logger.info(f"User created successfully with auto-confirmed email: ID={user_id}")

        except Exception as auth_error:
            error_msg = str(auth_error)
            logger.error(f"Supabase Auth Error: {error_msg}")


            # Check for different types of errors in the error message
            if "already registered" in error_msg.lower() or "user already registered" in error_msg.lower():
                raise HTTPException(status_code=400, detail="Email is already registered.")
            elif "invalid" in error_msg.lower() and "email" in error_msg.lower():
                raise HTTPException(status_code=400, detail="Invalid email format. Please use a valid email address.")
            elif "password" in error_msg.lower():
                raise HTTPException(status_code=400, detail="Password doesn't meet requirements. It should be at least 6 characters.")
            
            # Generic error
            raise HTTPException(status_code=400, detail=f"Registration error: {error_msg}")

        # **Step 2:** Create or update the profile with the role from signup form
        try:
            # Insert the user_id and role directly into the profiles table
            profile_data = {
                "user_id": user_id,
                "role": role  # Use the role from the signup form
            }
            
            # Upsert to handle both create and update cases
            profile_response = supabase.table('profiles').upsert(profile_data).execute()
            
            if hasattr(profile_response, 'error') and profile_response.error:
                logger.error(f"Profile creation error: {profile_response.error}")
                raise HTTPException(status_code=400, detail="Failed to create profile with selected role.")
            
            logger.info(f"Profile created/updated with role '{role}'")

        except HTTPException:
            raise
        except Exception as profile_error:
            logger.error(f"Error creating profile: {str(profile_error)}")
            raise HTTPException(status_code=400, detail="Profile creation failed.")
        return {
            "message": "Signup successful",
            "user_id": user_id,
            "role": role
        }

    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Unexpected signup error: {str(e)}")
        raise HTTPException(status_code=500, detail="Internal server error during signup.")

# Login route using Supabase authentication
@router.post("/login")
async def login_user(request: UserLogin):
    try:
        # Authenticate the user with Supabase
        auth_response = supabase.auth.sign_in_with_password({
            "email": request.email,
            "password": request.password
        })
        
        # Get the user's ID from the auth response
        user_id = auth_response.user.id
        
        # Fetch the user's role from the profiles table
        profile_response = supabase.table('profiles').select('role').eq('user_id', user_id).execute()
        
        # Check if we got a profile back
        if len(profile_response.data) == 0:
            # If no profile found, return a default role or error
            role = "Unknown"  # Or raise an error if a profile is required
        else:
            # Extract the role from the profile
            role = profile_response.data[0]['role']
        
        return {
            "message": "Login successful",
            "access_token": auth_response.session.access_token,
            "role": role,
            "user_id": user_id
        }
    except Exception as e:
        logger.error(f"Unexpected login error: {str(e)}")
        raise HTTPException(status_code=500, detail="Internal server error during login.")