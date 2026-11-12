# Examples of usage
#
# $ git_get_from_api "projects/2/pipelines/latest?ref=1c-13-8045"
# {
#   "id": 75967,
#   "iid": 26792,
#   "project_id": 2,
#   "sha": "d55eed91131e6db9d7f05a483bec848bde56acec",
#   "ref": "1c-13-8045",
#   "status": "manual",
#   "source": "push",
#   "created_at": "2023-04-20T18:33:26.206+03:00",
#   "updated_at": "2023-04-20T19:45:24.901+03:00",
#   "web_url": "https://git.postgrespro.ru/pgpro-dev/postgrespro/-/pipelines/75967",
#   "before_sha": "0000000000000000000000000000000000000000",
#   "tag": false,
#   "yaml_errors": null,
#   "user": {
#     "id": 88,
#     "username": "m.polyakova",
#     "name": "Marina Polyakova",
#     "state": "active",
#     "locked": false,
#     "avatar_url": "https://git.postgrespro.ru/uploads/-/system/user/avatar/88/avatar.png",
#     "web_url": "https://git.postgrespro.ru/m.polyakova"
#   },
#   "started_at": "2023-04-20T18:33:28.515+03:00",
#   "finished_at": null,
#   "committed_at": null,
#   "duration": 4269,
#   "queued_duration": 2,
#   "coverage": null,
#   "detailed_status": {
#     "icon": "status_manual",
#     "text": "Blocked",
#     "label": "waiting for manual action",
#     "group": "manual",
#     "tooltip": "manual action",
#     "has_details": false,
#     "details_path": "/pgpro-dev/postgrespro/-/pipelines/75967",
#     "illustration": null,
#     "favicon": "/assets/ci_favicons/favicon_status_manual-829a0804612cef47d9efc1618dba38325483657c847dba0546c3b9f0295bb36c.png"
#   },
#   "name": null
# }
#
# git_get_from_api "projects/2/pipelines/latest?ref=1c-13-8045" ".id"
# 75967
git_get_from_api()
{
    local URL_END=$1
    local JQ_FILTER=$2
    local CURL_OPTIONS=$3
    local REQUEST=$4

    if [ "${REQUEST}" == "" ]
    then
        local REQUEST="GET"
    fi

    curl --silent --request "${REQUEST}" --header "PRIVATE-TOKEN: ${GITLAB_ACCESS_TOKEN}" "https://git.postgrespro.ru/api/v4/${URL_END}" ${CURL_OPTIONS} |
    jq -r "${JQ_FILTER}"
}

# Examples of usage
#
# $ git_get_project_api_name
# pgpro-dev%2Fpostgrespro
#
# $ git_get_project_api_name "pgpro-dev/citus"
# pgpro-dev%2Fcitus
git_get_project_api_name()
{
    local PROJECT=$1

    if [ "${PROJECT}" == "" ]
    then
        local PROJECT="pgpro-dev/postgrespro"
    fi

    echo "${PROJECT}" | sed -E "s;/;%2F;g"
}

# Examples of usage
#
# $ git_get_link_for_pipeline 75967
# https://git.postgrespro.ru/pgpro-dev/postgrespro/-/pipelines/75967
git_get_link_for_pipeline()
{
    local PIPELINE=$1
    local PROJECT=$2

    if [ "${PIPELINE}" == "" ]
    then
        printf "git_get_link_for_pipeline: first argument (\$PIPELINE) is required\n"
        return 1
    fi

    if [ "${PROJECT}" == "" ]
    then
        local PROJECT="pgpro-dev/postgrespro"
    fi

    echo "https://git.postgrespro.ru/${PROJECT}/-/pipelines/${PIPELINE}"
}

# Examples of usage
#
# $ git_get_jobs_for_pipeline_from_api 265826 ".[] | .id"
# 2214659
# 2214658
# 2214657
# 2214656
# 2214655
# 2214654
# 2214653
# 2214652
# 2214651
# 2214650
# 2214649
# 2214648
# 2214647
# 2214646
# 2214645
# 2214644
# 2214643
# 2214642
# 2214641
# 2214640
# 2214639
# 2214638
# 2214637
# 2214636
# 2214635
# 2214634
git_get_jobs_for_pipeline_from_api()
{
    local GIT_JOB_SEARCH_SETTINGS="?per_page=100&include_retried=true"

    local PIPELINE=$1
    local JQ_FILTER=$2
    local PROJECT=$3

    if [ "${PIPELINE}" == "" ]
    then
        printf "git_get_jobs_for_pipeline_from_api: first argument (\$PIPELINE) is required\n"
        return 1
    fi

    git_get_from_api "projects/$(git_get_project_api_name "${PROJECT}")/pipelines/${PIPELINE}/jobs${GIT_JOB_SEARCH_SETTINGS}" "${JQ_FILTER}"
    git_get_from_api "projects/$(git_get_project_api_name "${PROJECT}")/pipelines/${PIPELINE}/bridges${GIT_JOB_SEARCH_SETTINGS}"  "${JQ_FILTER}"
}

# Examples of usage:
#
# $ git_get_downstream_pipelines 555223
# 557065 pgpro-dev/postgrespro Other (non-blocking, conditional) pipeline
# 555226 pgpro-dev/postgrespro Other (non-blocking, conditional) pipeline
# 555225 pgpro-dev/postgrespro Merge requests (manual) pipeline
# 555224 pgpro-dev/postgrespro Required pipeline
git_get_downstream_pipelines()
{
    local GIT_JOB_SEARCH_SETTINGS="?per_page=100&include_retried=true"
    local SEPARATOR=';'

    local PIPELINE=$1
    local PROJECT=$2

    if [ "${PIPELINE}" == "" ]
    then
        printf "git_get_downstream_pipelines: first argument (\$PIPELINE) is required\n"
        return 1
    fi

    git_get_from_api                                                                                 \
    "projects/$(git_get_project_api_name "${PROJECT}")/pipelines/${PIPELINE}/bridges${GIT_JOB_SEARCH_SETTINGS}"  \
    ".[] | (.downstream_pipeline.id|tostring) + \"${SEPARATOR}\" + (.downstream_pipeline.project_id|tostring) + \"${SEPARATOR}\" + .name"   |
    while IFS=${SEPARATOR} read DOWNSTREAM_PIPELINE DOWNSTREAM_PROJECT JOB_NAME
    do
        if [ "${DOWNSTREAM_PIPELINE}" != "null" ]
        then
            echo "${DOWNSTREAM_PIPELINE}" "$(git_get_from_api "projects/${DOWNSTREAM_PROJECT}" ".path_with_namespace")" "${JOB_NAME}"
        fi
    done
}

git_get_jobs_for_pipeline()
{
    local RED_COLOR='\033[0;31m'
    local YELLOW_COLOR='\033[0;33m'
    local GREEN_COLOR='\033[0;32m'
    local NO_COLOR='\033[0m'
    local SEPARATOR=';'

    local PIPELINE=$1
    local PROJECT=$2
    local NAME=$3

    if [ "${PIPELINE}" == "" ]
    then
        printf "git_get_jobs_for_pipeline: first argument (\$PIPELINE) is required\n"
        return 1
    fi

    if [ "${NAME}" == "" ]
    then
        local NAME="Main pipeline"
    fi

    echo "${NAME} $(git_get_link_for_pipeline "${PIPELINE}" "${PROJECT}")"

    git_get_jobs_for_pipeline_from_api                                                                      \
    "${PIPELINE}"                                                                                           \
    ".[] | .status + \"${SEPARATOR}\" + .stage  + \"${SEPARATOR}\" + .name + \"${SEPARATOR}\" + .web_url"   \
    "${PROJECT}"    |

    sed -E "s/^failed${SEPARATOR}/1 failed${SEPARATOR}/g;s/^canceled${SEPARATOR}/2 canceled${SEPARATOR}/g;s/^running${SEPARATOR}/3 running${SEPARATOR}/g;s/^pending${SEPARATOR}/4 pending${SEPARATOR}/g;s/^success${SEPARATOR}/5 success${SEPARATOR}/g;s/^manual${SEPARATOR}/6 manual${SEPARATOR}/g" |

    sed -E "s/${SEPARATOR}Validation${SEPARATOR}/${SEPARATOR}1 Validation${SEPARATOR}/g;s/${SEPARATOR}Downstream${SEPARATOR}/${SEPARATOR}2 Downstream${SEPARATOR}/g" |
    sed -E "s/${SEPARATOR}Check-world${SEPARATOR}/${SEPARATOR}1 Check-world${SEPARATOR}/g;s/${SEPARATOR}Additional${SEPARATOR}/${SEPARATOR}2 Additional${SEPARATOR}/g" |
    sed -E "s/${SEPARATOR}Contrib \(conditional\)${SEPARATOR}/${SEPARATOR}1 Contrib (conditional)${SEPARATOR}/g;s/${SEPARATOR}Other \(manual\)${SEPARATOR}/${SEPARATOR}2 Other (manual)${SEPARATOR}/g" |

    sed -E "s/${SEPARATOR}setup${SEPARATOR}/${SEPARATOR}1 setup${SEPARATOR}/g;s/${SEPARATOR}test${SEPARATOR}/${SEPARATOR}2 test${SEPARATOR}/g;s/${SEPARATOR}teardown${SEPARATOR}/${SEPARATOR}3 teardown${SEPARATOR}/g;s/${SEPARATOR}notify${SEPARATOR}/${SEPARATOR}4 notify${SEPARATOR}/g" |

    sort -t${SEPARATOR} -k2,3 -k1 |

    sed -E "s/^1 failed${SEPARATOR}/failed${SEPARATOR}/g;s/^2 canceled${SEPARATOR}/canceled${SEPARATOR}/g;s/^3 running${SEPARATOR}/running${SEPARATOR}/g;s/^4 pending${SEPARATOR}/pending${SEPARATOR}/g;s/^5 success${SEPARATOR}/success${SEPARATOR}/g;s/^6 manual${SEPARATOR}/manual${SEPARATOR}/g" |

    sed -E "s/${SEPARATOR}1 Validation${SEPARATOR}/${SEPARATOR}Validation${SEPARATOR}/g;s/${SEPARATOR}2 Downstream${SEPARATOR}/${SEPARATOR}Downstream${SEPARATOR}/g" |
    sed -E "s/${SEPARATOR}1 Check-world${SEPARATOR}/${SEPARATOR}Check-world${SEPARATOR}/g;s/${SEPARATOR}2 Additional${SEPARATOR}/${SEPARATOR}Additional${SEPARATOR}/g" |
    sed -E "s/${SEPARATOR}1 Contrib \(conditional\)${SEPARATOR}/${SEPARATOR}Contrib (conditional)${SEPARATOR}/g;s/${SEPARATOR}2 Other \(manual\)${SEPARATOR}/${SEPARATOR}Other (manual)${SEPARATOR}/g" |

    sed -E "s/${SEPARATOR}1 setup${SEPARATOR}/${SEPARATOR}setup${SEPARATOR}/g;s/${SEPARATOR}2 test${SEPARATOR}/${SEPARATOR}test${SEPARATOR}/g;s/${SEPARATOR}3 teardown${SEPARATOR}/${SEPARATOR}teardown${SEPARATOR}/g;s/${SEPARATOR}4 notify${SEPARATOR}/${SEPARATOR}notify${SEPARATOR}/g;" |

    while IFS=${SEPARATOR} read STATUS STAGE NAME URL
    do
        if [ "${STATUS}" == "failed" ] ||
           [ "${STATUS}" == "canceled" ]
        then
            printf "${RED_COLOR}%-10s${NO_COLOR}" "${STATUS}"
        elif [ "${STATUS}" == "running" ] ||
             [ "${STATUS}" == "pending" ]
        then
            printf "${YELLOW_COLOR}%-10s${NO_COLOR}" "${STATUS}"
        elif [ "${STATUS}" == "success" ]
        then
            printf "${GREEN_COLOR}%-10s${NO_COLOR}" "${STATUS}"
        else
            printf "%-10s" "${STATUS}"
        fi
        printf "${SEPARATOR}%-25s${SEPARATOR}%-35s${SEPARATOR}%s\n" "${STAGE}" "${NAME}" "${URL}"
    done |
    sed "s/${SEPARATOR}//g"

    echo

    while read DOWNSTREAM_PIPELINE DOWNSTREAM_PROJECT DOWNSTREAM_NAME; do
        git_get_jobs_for_pipeline "${DOWNSTREAM_PIPELINE}" "${DOWNSTREAM_PROJECT}" "${DOWNSTREAM_NAME}"
    done < <(git_get_downstream_pipelines "${PIPELINE}" "${PROJECT}")
}

git_get_jobs_for_last_pipelines()
{
    local BRANCHE_INFOS=("${@}")

    for BRANCH_INFO in "${BRANCHE_INFOS[@]}"
    do
        local BRANCH="$(echo "${BRANCH_INFO}" | cut -d ' ' -f1)"

        local PROJECT=""
        if [ "${BRANCH_INFO}" != "${BRANCH}" ]
        then
            local PROJECT="$(echo "${BRANCH_INFO}" | cut -d ' ' -f2)"
        fi

        printf "\nBRANCH ${BRANCH}\n"
        git_get_jobs_for_pipeline "$(git_get_from_api "projects/$(git_get_project_api_name "${PROJECT}")/pipelines/latest?ref=${BRANCH}" ".id")" "${PROJECT}"
    done
}

# Examples of usage:
#
# $ find_parameter_in_list ab "A b" && echo "OK"
# OK
find_parameter_in_list()
{
    local PARAMETER=$1
    local CHECKED_PARAMETERS=$2

    if [ "${PARAMETER}" == "" ]
    then
        printf "find_parameter_in_list: first argument (\$PARAMETER) is required\n"
        return 1
    fi

    if [ "${CHECKED_PARAMETERS}" == "" ]
    then
        printf "find_parameter_in_list: second argument (\$CHECKED_PARAMETERS) is required\n"
        return 1
    fi

    # Remove spaces from PARAMETER.
    local PARAMETER="${PARAMETER// /}"

    for CHECKED_PARAMETER in ${CHECKED_PARAMETERS}
    do
        # Check if CHECKED_PARAMETER is a case-insensitive prefix of PARAMETER.
        if [[ "${PARAMETER^^}" == "${CHECKED_PARAMETER^^}"* ]]
        then
            return 0
        fi
    done

    return 1
}

git_manage_jobs_for_pipeline()
{
    local USAGE='
Usage:
  git_manage_jobs_for_pipeline pipeline [canceled_stages] [canceled_job_names] [runned_stages] [runned_job_names] [project] [name]
'
    local RED_COLOR='\033[0;31m'
    local GREEN_COLOR='\033[0;32m'
    local NO_COLOR='\033[0m'
    local SEPARATOR=';'

    local OPTIND
    while getopts "h" opt
    do
        case $opt in
            h) echo "$USAGE"
               return;;
            *) echo 'Error in command line parsing' >&2
               return 1
        esac
    done
    shift $(($OPTIND - 1))

    local PIPELINE=$1
    local CANCELED_STAGES=$2
    local CANCELED_JOB_NAMES=$3
    local RUNNED_STAGES=$4
    local RUNNED_JOB_NAMES=$5
    local PROJECT=$6
    local NAME=$7

    if [ "${PIPELINE}" == "" ]
    then
        printf "git_manage_jobs_for_pipeline: first argument (\$PIPELINE) is required\n"
        return 1
    fi

    if [ "${CANCELED_STAGES}" == "" ] &&
       [ "${CANCELED_JOB_NAMES}" == "" ] &&
       [ "${RUNNED_STAGES}" == "" ] &&
       [ "${RUNNED_JOB_NAMES}" == "" ]
    then
        printf "git_manage_jobs_for_pipeline: second argument (\$CANCELED_STAGES) or third argument (\$CANCELED_JOB_NAMES) or fourth argument (\$RUNNED_STAGES) or fifth argument (\$RUNNED_JOB_NAMES) is required\n"
        return 1
    fi

    if [ "${PROJECT}" == "" ]
    then
        local PROJECT="pgpro-dev/postgrespro"
    fi

    if [ "${NAME}" == "" ]
    then
        local NAME="Main pipeline"
    fi

    echo "${NAME} $(git_get_link_for_pipeline "${PIPELINE}" "${PROJECT}")"

    git_get_jobs_for_pipeline_from_api                                                               \
    "${PIPELINE}"                                                                                               \
    ".[] | .stage  + \"${SEPARATOR}\" + .status + \"${SEPARATOR}\" + .name + \"${SEPARATOR}\" + (.id|tostring)" \
    "${PROJECT}"    |

    sed -E "s/^Validation${SEPARATOR}/1 Validation${SEPARATOR}/g;s/^Downstream${SEPARATOR}/2 Downstream${SEPARATOR}/g" |
    sed -E "s/^Check-world${SEPARATOR}/1 Check-world${SEPARATOR}/g;s/^Additional${SEPARATOR}/2 Additional${SEPARATOR}/g" |
    sed -E "s/^Contrib \(conditional\)${SEPARATOR}/1 Contrib (conditional)${SEPARATOR}/g;s/^Other \(manual\)${SEPARATOR}/2 Other (manual)${SEPARATOR}/g" |

    sed -E "s/^setup${SEPARATOR}/1 setup${SEPARATOR}/g;s/^test${SEPARATOR}/2 test${SEPARATOR}/g;s/^teardown${SEPARATOR}/3 teardown${SEPARATOR}/g;s/^notify${SEPARATOR}/4 notify${SEPARATOR}/g" |

    sort -t${SEPARATOR} -k1,2 |

    sed -E "s/^1 Validation${SEPARATOR}/Validation${SEPARATOR}/g;s/^2 Downstream${SEPARATOR}/Downstream${SEPARATOR}/g" |
    sed -E "s/^1 Check-world${SEPARATOR}/Check-world${SEPARATOR}/g;s/^2 Additional${SEPARATOR}/Additional${SEPARATOR}/g" |
    sed -E "s/^1 Contrib \(conditional\)${SEPARATOR}/Contrib (conditional)${SEPARATOR}/g;s/^2 Other \(manual\)${SEPARATOR}/Other (manual)${SEPARATOR}/g" |

    sed -E "s/^1 setup${SEPARATOR}/setup${SEPARATOR}/g;s/^2 test${SEPARATOR}/test${SEPARATOR}/g;s/^3 teardown${SEPARATOR}/teardown${SEPARATOR}/g;s/^4 notify${SEPARATOR}/notify${SEPARATOR}/g" |

    while IFS=${SEPARATOR} read STAGE STATUS NAME JOB
    do
        local CANCEL_JOB=false
        local RUN_JOB=false

        if [ ${CANCEL_JOB} == false ] &&
           [ "${CANCELED_STAGES}" != "" ] &&
           find_parameter_in_list "${STAGE}" "${CANCELED_STAGES}"
        then
            local CANCEL_JOB=true
        fi

        if [ ${CANCEL_JOB} == false ] &&
           [ "${CANCELED_JOB_NAMES}" != "" ] &&
           find_parameter_in_list "${NAME}" "${CANCELED_JOB_NAMES}"
        then
            local CANCEL_JOB=true
        fi

        if [ ${RUN_JOB} == false ] &&
           [ "${RUNNED_STAGES}" != "" ] &&
           find_parameter_in_list "${STAGE}" "${RUNNED_STAGES}"
        then
            local RUN_JOB=true
        fi

        if [ ${RUN_JOB} == false ] &&
           [ "${RUNNED_JOB_NAMES}" != "" ] &&
           find_parameter_in_list "${NAME}" "${RUNNED_JOB_NAMES}"
        then
            local RUN_JOB=true
        fi

        if [ ${RUN_JOB} == true ] && [ ${CANCEL_JOB} == false ]
        then
            if [ "${STATUS}" == "manual" ]
            then
                # For a job in manual status, trigger an action to start the job.
                local JOB="$(git_get_from_api "projects/$(git_get_project_api_name "${PROJECT}")/jobs/${JOB}/play" ".id" "" "POST")"
            else
                local JOB="$(git_get_from_api "projects/$(git_get_project_api_name "${PROJECT}")/jobs/${JOB}/retry" ".id" "" "POST")"
            fi

            if [ "${JOB}" == "null" ]
            then
                printf "%-20s" "ignore (${STATUS})"
            else
                printf "${GREEN_COLOR}%-20s${NO_COLOR}" "run"
            fi
        elif [ ${CANCEL_JOB} == true ]
        then
            local JOB="$(git_get_from_api "projects/$(git_get_project_api_name "${PROJECT}")/jobs/${JOB}/cancel" ".id" "" "POST")"

            if [ "${JOB}" == "null" ]
            then
                printf "%-20s" "ignore (${STATUS})"
            else
                printf "${RED_COLOR}%-20s${NO_COLOR}" "cancel"
            fi
        else
            printf "%-20s" "ignore"
        fi

        printf "${SEPARATOR}%-25s${SEPARATOR}%-35s${SEPARATOR}%s\n" "${STAGE}" "${NAME}" "https://git.postgrespro.ru/${PROJECT}/-/jobs/${JOB}"
    done |
    sed "s/${SEPARATOR}//g"

    echo

    while read DOWNSTREAM_PIPELINE DOWNSTREAM_PROJECT DOWNSTREAM_NAME; do
        git_manage_jobs_for_pipeline "${DOWNSTREAM_PIPELINE}" "${CANCELED_STAGES}" "${CANCELED_JOB_NAMES}" "${RUNNED_STAGES}" "$RUNNED_JOB_NAMES" "${DOWNSTREAM_PROJECT}" "${DOWNSTREAM_NAME}"
    done < <(git_get_downstream_pipelines "${PIPELINE}" "${PROJECT}")
}

git_run_pipeline_for_branch()
{
    local USAGE='
Usage:
  git_run_pipeline_for_branch [branch] [canceled_stages] [canceled_job_names] [runned_stages] [runned_job_names] [pipeline_branch_ref] [script_branch_ref] [postgrespro_script_branch_ref] [postgres_doc_branch_ref] [project]
'

    local OPTIND
    while getopts "h" opt
    do
        case $opt in
            h) echo "$USAGE"
               return;;
            *) echo 'Error in command line parsing' >&2
               return 1
        esac
    done
    shift $(($OPTIND - 1))

    local BRANCH=$1
    local CANCELED_STAGES=$2
    local CANCELED_JOB_NAMES=$3
    local RUNNED_STAGES=$4
    local RUNNED_JOB_NAMES=$5
    local PIPELINE_BRANCH_REF=$6
    local SCRIPT_BRANCH_REF=$7
    local POSTGRESPRO_SCRIPT_BRANCH_REF=$8
    local POSTGRES_DOC_BRANCH_REF=$9
    local PROJECT=${10}

    if [ "${BRANCH}" == "" ]
    then
        local BRANCH="$(git_get_from_api "projects/$(git_get_project_api_name "${PROJECT}")" ".default_branch")"
    fi

    local CURL_OPTIONS=""
    if [ "${PIPELINE_BRANCH_REF}" != "" ]
    then
        local CURL_OPTIONS="${CURL_OPTIONS} --form variables[][key]=PIPELINE_BRANCH_REF --form variables[][value]=${PIPELINE_BRANCH_REF}"
    fi
    if [ "${SCRIPT_BRANCH_REF}" != "" ]
    then
        local CURL_OPTIONS="${CURL_OPTIONS} --form variables[][key]=SCRIPT_BRANCH_REF --form variables[][value]=${SCRIPT_BRANCH_REF}"
    fi
    if [ "${POSTGRESPRO_SCRIPT_BRANCH_REF}" != "" ]
    then
        local CURL_OPTIONS="${CURL_OPTIONS} --form variables[][key]=POSTGRESPRO_SCRIPT_BRANCH_REF --form variables[][value]=${POSTGRESPRO_SCRIPT_BRANCH_REF}"
    fi
    if [ "${POSTGRES_DOC_BRANCH_REF}" != "" ]
    then
        local CURL_OPTIONS="${CURL_OPTIONS} --form variables[][key]=POSTGRES_DOC_BRANCH_REF --form variables[][value]=${POSTGRES_DOC_BRANCH_REF}"
    fi

    local PIPELINE="$(git_get_from_api "projects/$(git_get_project_api_name "${PROJECT}")/pipeline?ref=${BRANCH}" ".id" "${CURL_OPTIONS}" "POST")"

    if [ "${CANCELED_STAGES}" != "" ] ||
       [ "${CANCELED_JOB_NAMES}" != "" ] ||
       [ "${RUNNED_STAGES}" != "" ] ||
       [ "${RUNNED_JOB_NAMES}" != "" ]
    then
        git_manage_jobs_for_pipeline "${PIPELINE}" "${CANCELED_STAGES}" "${CANCELED_JOB_NAMES}" "${RUNNED_STAGES}" "${RUNNED_JOB_NAMES}" "${PROJECT}"
    else
        echo "${BRANCH} $(git_get_link_for_pipeline "${PIPELINE}" "${PROJECT}")"
    fi
}