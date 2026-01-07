#!/bin/bash

set -e

if [ -z "$2" ]; then
    echo "Usage: $0 SUBJECT_AREA course_num1 [ course_num2 ... ]"
    exit 1
fi

SUBJECT_AREA=${1}
subject_area="$(echo "$SUBJECT_AREA" | tr '[:upper:]' '[:lower:]')"
shift
course_list="$*"

echo $SUBJECT_AREA
echo $course_list

for number in ${course_list}; do
    echo number: $number
    name="${subject_area}${number}"

    if [ -d ${name} ]; then
        echo ${name} exists
    else
        # Create parent directory for the org
        mkdir ${name}
    fi

    (
        cd ${name}

        if [ -d berkeley-${name}.github.io ]; then
            echo berkeley-${name}.github.io exists. ; continue
        fi

        # Create initial course overview page from template
        gh repo create \
          --clone --public \
          --template https://github.com/berkeley-scf/course-overview \
          berkeley-${name}/berkeley-${name}.github.io
          

        wait=2
        echo Created repo. Sleeping ${wait}s.
        sleep $wait

        cd berkeley-${name}.github.io

        # `until` is used because github sometimes errors out on rapid calls.


        # Append variable
        sed -i -e "/SIS_SUBJECT_AREA/s/=/=${SUBJECT_AREA}/" .env
        sed -i -e "/SIS_CATALOG_NUMBER/s/=/=${number}/" .env
        until gh variable set -f .env ; do sleep 2 ; done
        until gh secret set -f ../../sis-courses.env ; do sleep 2; done

        git add .github .env

        git mv .github/scripts/override.yml .github/scripts/override.yml.disable

        git commit -m "Update CI."

        until git push ; do sleep 2 ; done

        until gh workflow run update.yml ; do sleep 2 ; done
    )
done

