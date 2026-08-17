# portant_service.py
import os
import httpx
from fastapi import HTTPException
from typing import List, Dict, Any, Optional

class PortantService:
    def __init__(self):
        self.api_key = os.getenv("PORTANT_API_KEY")
        if not self.api_key:
            raise ValueError("PORTANT_API_KEY environment variable is not set")
        
        # Default to v0 API with trailing slash if no URL provided
        self.base_url = os.getenv("PORTANT_API_URL", "https://api.portant.co/v0/")
        self.headers = {
            "Content-Type": "application/json",
            "Authorization": self.api_key  # Fixed typo (removed colon after Authorization)
        }

    async def create_template(self, name: str, file_base64: str, variables: List[str]) -> Dict[str, Any]:
        """Create a new template in Portant"""
        async with httpx.AsyncClient() as client:
            response = await client.post(
                f"{self.base_url}templates/",  # Added trailing slash
                headers=self.headers,
                json={
                    "name": name,
                    "file": file_base64,
                    "variables": variables
                }
            )
            if response.status_code not in (200, 201):
                raise HTTPException(
                    status_code=response.status_code,
                    detail=f"Error creating template: {response.text}"
                )
            return response.json()
    
    async def get_templates(self) -> List[Dict[str, Any]]:
        """Get all templates from Portant"""
        async with httpx.AsyncClient() as client:
            response = await client.get(
                f"{self.base_url}templates/",  # Added trailing slash
                headers=self.headers
            )
            if response.status_code != 200:
                raise HTTPException(
                    status_code=response.status_code,
                    detail="Error fetching templates from Portant API"
                )
            return response.json()
    
    async def generate_document(
        self,
        template_id: str,
        form_data: Dict[str, Any],
        signers: List[Dict[str, Any]],
        callback_url: Optional[str] = None
    ) -> Dict[str, Any]:
        """Generate document using a template"""
        async with httpx.AsyncClient() as client:
            response = await client.post(
                f"{self.base_url}templates/{template_id}/generate/",  # Updated endpoint with trailing slash
                headers=self.headers,
                json={
                    "data": {  # Changed structure to match Portant v0 API
                        "form_data": form_data,
                        "signers": signers
                    },
                    "callback_url": callback_url
                }
            )
            if response.status_code not in (200, 201):
                raise HTTPException(
                    status_code=response.status_code,
                    detail=f"Error generating document: {response.text}"
                )
            return response.json()
    
    async def get_document_status(self, document_id: str) -> Dict[str, Any]:
        """Check status of a generated document"""
        async with httpx.AsyncClient() as client:
            response = await client.get(
                f"{self.base_url}documents/{document_id}/",  # Updated endpoint with trailing slash
                headers=self.headers
            )
            if response.status_code != 200:
                raise HTTPException(
                    status_code=response.status_code,
                    detail=f"Error fetching document status: {response.text}"
                )
            return response.json()
    
    async def get_document_content(self, document_id: str) -> bytes:
        """Download generated document content"""
        async with httpx.AsyncClient() as client:
            response = await client.get(
                f"{self.base_url}documents/{document_id}/content/",  # Added trailing slash
                headers=self.headers
            )
            if response.status_code != 200:
                raise HTTPException(
                    status_code=response.status_code,
                    detail=f"Error fetching document content: {response.text}"
                )
            return response.content
    
    async def cancel_document(self, document_id: str) -> bool:
        """Cancel a pending document"""
        async with httpx.AsyncClient() as client:
            response = await client.post(
                f"{self.base_url}documents/{document_id}/cancel/",  # Added trailing slash
                headers=self.headers
            )
            if response.status_code != 200:
                raise HTTPException(
                    status_code=response.status_code,
                    detail=f"Error canceling document: {response.text}"
                )
            return True