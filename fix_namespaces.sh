#!/bin/bash

# Create a log file
LOG_FILE="/tmp/flutter_namespace_fix.log"
echo "Starting namespace fix script" > $LOG_FILE

# Function to extract package name from AndroidManifest.xml
extract_package_name() {
    local manifest_file=$1
    if [ -f "$manifest_file" ]; then
        package=$(grep -o 'package="[^"]*"' "$manifest_file" | head -1 | sed 's/package="//;s/"//')
        echo "$package"
    else
        echo ""
    fi
}

# Find all Android plugin directories in the pub cache
find ~/.pub-cache/hosted/pub.dev -path "*/android/build.gradle" | while read -r gradle_file; do
    plugin_dir=$(dirname "$gradle_file")
    plugin_name=$(basename "$(dirname "$(dirname "$gradle_file")")")
    
    echo "Processing plugin: $plugin_name" | tee -a $LOG_FILE
    
    # Check if namespace is already defined
    if grep -q "namespace" "$gradle_file"; then
        echo "  Namespace already defined in $plugin_name" | tee -a $LOG_FILE
        continue
    fi
    
    # Look for AndroidManifest.xml to extract package name
    manifest_file=$(find "$plugin_dir" -name "AndroidManifest.xml" | head -1)
    package=$(extract_package_name "$manifest_file")
    
    if [ -n "$package" ]; then
        echo "  Adding namespace \"$package\" to $plugin_name" | tee -a $LOG_FILE
        
        # Create a temporary file
        temp_file=$(mktemp)
        
        # Add namespace to the android block
        awk -v package="$package" '
        /android {/ {
            print $0
            print "    namespace \"" package "\""
            next
        }
        { print }
        ' "$gradle_file" > "$temp_file"
        
        # Replace the original file with the modified one
        mv "$temp_file" "$gradle_file"
        
        echo "  Successfully added namespace to $plugin_name" | tee -a $LOG_FILE
    else
        echo "  WARNING: Could not find package name for $plugin_name" | tee -a $LOG_FILE
    fi
done

echo "Script completed. Check $LOG_FILE for details."
