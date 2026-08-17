import os
from fastapi import FastAPI
from routes import profile_service
from routes import user_routes, emergency_routes, document_routes
from fastapi.middleware.cors import CORSMiddleware
from dotenv import load_dotenv
from routes.event_routes import router as event_router



load_dotenv()  # This loads the environment variables from .env file

app = FastAPI()

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Allow all origins (use specific URLs in production)
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(user_routes.router)
app.include_router(profile_service.router)
app.include_router(emergency_routes.router, prefix="/api/emergency", tags=["emergency"])
app.include_router(document_routes.router, prefix="/api/documents", tags=["documents"])
app.include_router(event_router, prefix="/api", tags=["Events"])

@app.get("/")
def root():
    return {"message": "Welcome to Officified API"}
# Debugging: Print available routes on startup
@app.on_event("startup")
async def startup_event():
    print("Available routes:")
    for route in app.routes:
        print(f"{route.path} - {route.methods}")

# Check if PORTANT_API_KEY is set
if not os.getenv("PORTANT_API_KEY"):
    raise RuntimeError("PORTANT_API_KEY is missing. Set it in your .env file.")
