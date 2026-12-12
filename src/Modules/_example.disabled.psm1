Set-StrictMode -Version Latest

# Example custom pack (disabled by filename). Copy to e.g. MyTools.psm1,
# rename the file, and implement Get-CustomTools returning tool definitions
# in the schema documented in src/Core/Catalog.psm1 and ROADMAP.md.
# Files matching *.disabled.* are ignored by the catalog loader.

function Get-CustomTools {
    [CmdletBinding()]
    param()
    return @(
        [pscustomobject]@{
            Id              = 'example-calculator'
            Name            = 'Example: Calculator'
            Category        = 'custom'
            Description     = 'Launches Calculator (example custom tool; rename or delete this pack).'
            ActionType      = 'GuiTool'
            Target          = 'calc.exe'
            RequiresAdmin   = $false
            Risk            = 'Safe'
        }
    )
}

Export-ModuleMember -Function @('Get-CustomTools')
