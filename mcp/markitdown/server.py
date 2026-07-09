#!/usr/bin/env python3
"""MCP server wrapping markitdown for document-to-markdown conversion.

Exposes a `read_document` tool that agents use instead of the regular read tool
for PDF, DOCX, PPTX, XLSX, images, HTML, and other non-plaintext documents.
"""

import subprocess
from pathlib import Path

from mcp.server import Server
from mcp.server.stdio import stdio_server
from mcp.types import Tool, TextContent

MARKITDOWN_BIN = "/home/phuc/.local/bin/markitdown"

server = Server("markitdown-mcp")


@server.list_tools()
async def list_tools() -> list[Tool]:
    return [
        Tool(
            name="read_document",
            description=(
                "Convert any document file (PDF, DOCX, PPTX, XLSX, images, HTML, "
                "CSV, XML, JSON, ZIP, EPUB, etc.) to clean markdown text using "
                "Microsoft's markitdown. "
                "USE THIS TOOL INSTEAD of the regular 'read' tool whenever you "
                "need to view the contents of a document file. "
                "This tool accepts a file path and returns the extracted text as markdown."
            ),
            inputSchema={
                "type": "object",
                "properties": {
                    "file_path": {
                        "type": "string",
                        "description": (
                            "Absolute or relative path to the document file to convert. "
                            "Supports: .pdf .docx .pptx .xlsx .jpg .png .html .csv .xml .json .zip .epub and more."
                        ),
                    }
                },
                "required": ["file_path"],
            },
        )
    ]


@server.call_tool()
async def call_tool(name: str, arguments: dict) -> list[TextContent]:
    if name != "read_document":
        raise ValueError(f"Unknown tool: {name}")

    file_path = arguments["file_path"]
    path = Path(file_path)

    if not path.exists():
        return [
            TextContent(
                type="text",
                text=f"❌ File not found: {file_path}",
            )
        ]

    try:
        result = subprocess.run(
            [MARKITDOWN_BIN, str(path)],
            capture_output=True,
            text=True,
            timeout=120,
        )
        if result.returncode != 0:
            return [
                TextContent(
                    type="text",
                    text=f"❌ markitdown error:\n{result.stderr}",
                )
            ]
        return [
            TextContent(
                type="text",
                text=result.stdout,
            )
        ]
    except subprocess.TimeoutExpired:
        return [
            TextContent(
                type="text",
                text=f"❌ Conversion timed out for: {file_path}",
            )
        ]
    except Exception as e:
        return [
            TextContent(
                type="text",
                text=f"❌ Error: {e}",
            )
        ]


def main():
    import asyncio
    asyncio.run(_async_main())


async def _async_main():
    async with stdio_server() as (read_stream, write_stream):
        await server.run(
            read_stream,
            write_stream,
            server.create_initialization_options(),
        )


if __name__ == "__main__":
    main()
