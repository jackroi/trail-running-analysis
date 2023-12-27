#!/bin/bash

# Check if at least two arguments are provided
if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <output_file> <input_file1> <input_file2> [...]"
    exit 1
fi

# Get the output file name
output_file="$1"
shift  # Remove the output file name from the arguments

# Create or truncate the output file
> "$output_file"

# Loop through input files
for input_file in "$@"; do
    # Check if the file exists
    if [ ! -e "$input_file" ]; then
        echo "File not found: $input_file"
        exit 1
    fi

    # Concatenate the files, excluding the header from all but the first file
    if [ -s "$output_file" ]; then
        # Exclude the header from all but the first file
        awk 'NR > 1' "$input_file" >> "$output_file"
    else
        # Include the header from the first file
        cat "$input_file" >> "$output_file"
    fi
done

echo "Files joined successfully. Output saved to: $output_file"
